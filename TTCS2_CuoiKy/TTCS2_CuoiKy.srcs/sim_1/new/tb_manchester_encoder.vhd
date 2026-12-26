library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_manchester_encoder is
end tb_manchester_encoder;

architecture sim of tb_manchester_encoder is
    constant CLK_PERIOD : time := 10 ns; -- 100 MHz

    signal clk            : std_logic := '0';
    signal rst_n          : std_logic := '0';
    signal data_in        : std_logic_vector(7 downto 0) := (others => '0');
    signal data_valid     : std_logic := '0';
    signal manchester_out : std_logic;
    signal busy           : std_logic;
    signal done           : std_logic;

    procedure send_byte(
        signal d_in    : out std_logic_vector(7 downto 0);
        signal d_valid : out std_logic;
        signal b_sig   : in  std_logic;
        constant val   : in  std_logic_vector(7 downto 0)
    ) is
    begin
        wait until rising_edge(clk) and b_sig = '0';
        d_in    <= val;
        d_valid <= '1';
        wait until rising_edge(clk);
        d_valid <= '0';
        wait until rising_edge(clk) and b_sig = '1';
    end procedure;
begin
    clk <= not clk after CLK_PERIOD / 2;

    uut: entity work.manchester_encoder
        generic map (
            CLK_FREQ  => 100_000_000,
            DATA_RATE => 200_000
        )
        port map (
            clk            => clk,
            rst_n          => rst_n,
            data_in        => data_in,
            data_valid     => data_valid,
            manchester_out => manchester_out,
            busy           => busy,
            done           => done
        );

    stim: process
    begin
        -- Reset không ??ng b? ban ??u
        rst_n <= '0';
        wait for 35 ns;
        rst_n <= '1';
        wait for 50 ns;

        -- 1. Test 1 byte (0xA5)
        send_byte(data_in, data_valid, busy, x"A5");
        wait until rising_edge(done);
        wait for 20 us;

        -- 2. Test nhi?u byte liên ti?p (0x48, 0x45, 0x4C, 0x4C, 0x4F -> "HELLO")
        send_byte(data_in, data_valid, busy, x"48");
        wait until rising_edge(done);

        -- Th? reset không ??ng b? gi?a ch?ng khi ?ang phát byte k? ti?p
        send_byte(data_in, data_valid, busy, x"45");
        wait for 15 us;
        rst_n <= '0';
        wait for 25 ns;
        assert manchester_out = '1' and busy = '0'
            report "Loi async reset tren encoder" severity error;
        rst_n <= '1';
        wait for 5 us;

        -- G?i ti?p chu?i "ELLO"
        send_byte(data_in, data_valid, busy, x"45");
        wait until rising_edge(done);
        send_byte(data_in, data_valid, busy, x"4C");
        wait until rising_edge(done);
        send_byte(data_in, data_valid, busy, x"4C");
        wait until rising_edge(done);
        send_byte(data_in, data_valid, busy, x"4F");
        wait until rising_edge(done);

        wait for 20 us;
        assert false report "Ket thuc tb_manchester_encoder" severity failure;
    end process;
end sim;