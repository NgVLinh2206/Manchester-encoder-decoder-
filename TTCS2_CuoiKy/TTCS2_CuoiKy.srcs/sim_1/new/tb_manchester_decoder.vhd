library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_manchester_decoder is
end tb_manchester_decoder;

architecture sim of tb_manchester_decoder is
    constant CLK_PERIOD : time := 10 ns; -- 100 MHz

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';
    signal tx_data  : std_logic_vector(7 downto 0) := (others => '0');
    signal tx_valid : std_logic := '0';
    signal man_line : std_logic;
    signal enc_busy : std_logic;
    signal enc_done : std_logic;
    signal rx_data  : std_logic_vector(7 downto 0);
    signal rx_valid : std_logic;
    signal dec_busy : std_logic;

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

    procedure check_byte(
        signal r_data  : in std_logic_vector(7 downto 0);
        signal r_valid : in std_logic;
        constant exp   : in std_logic_vector(7 downto 0)
    ) is
    begin
        wait until rising_edge(clk) and r_valid = '1';
        assert r_data = exp
            report "Sai du lieu giai ma: nhan " & integer'image(to_integer(unsigned(r_data))) &
                   " ky vong " & integer'image(to_integer(unsigned(exp)))
            severity error;
    end procedure;
begin
    clk <= not clk after CLK_PERIOD / 2;

    u_enc: entity work.manchester_encoder
        generic map (
            CLK_FREQ  => 100_000_000,
            DATA_RATE => 200_000
        )
        port map (
            clk            => clk,
            rst_n          => rst_n,
            data_in        => tx_data,
            data_valid     => tx_valid,
            manchester_out => man_line,
            busy           => enc_busy,
            done           => enc_done
        );

    u_dec: entity work.manchester_decoder
        generic map (
            CLK_FREQ  => 100_000_000,
            DATA_RATE => 200_000
        )
        port map (
            clk        => clk,
            rst_n      => rst_n,
            rx_in      => man_line,
            data_out   => rx_data,
            data_valid => rx_valid,
            busy       => dec_busy
        );

    stim_tx: process
    begin
        rst_n <= '0';
        wait for 35 ns;
        rst_n <= '1';
        wait for 50 ns;

        -- 1. Test 1 byte
        send_byte(tx_data, tx_valid, enc_busy, x"3C");
        wait until rising_edge(enc_done);
        wait for 20 us;

        -- 2. Test nhieu byte lien tiep ("HELLO")
        send_byte(tx_data, tx_valid, enc_busy, x"48"); -- 'H'
        wait until rising_edge(enc_done);
        send_byte(tx_data, tx_valid, enc_busy, x"45"); -- 'E'
        wait until rising_edge(enc_done);
        send_byte(tx_data, tx_valid, enc_busy, x"4C"); -- 'L'
        wait until rising_edge(enc_done);
        send_byte(tx_data, tx_valid, enc_busy, x"4C"); -- 'L'
        wait until rising_edge(enc_done);
        send_byte(tx_data, tx_valid, enc_busy, x"4F"); -- 'O'
        wait until rising_edge(enc_done);

        wait for 100 us;
        assert false report "Ket thuc tb_manchester_decoder" severity failure;
    end process;

    check_rx: process
    begin
        check_byte(rx_data, rx_valid, x"3C");
        check_byte(rx_data, rx_valid, x"48");
        check_byte(rx_data, rx_valid, x"45");
        check_byte(rx_data, rx_valid, x"4C");
        check_byte(rx_data, rx_valid, x"4C");
        check_byte(rx_data, rx_valid, x"4F");
        wait;
    end process;
end sim;