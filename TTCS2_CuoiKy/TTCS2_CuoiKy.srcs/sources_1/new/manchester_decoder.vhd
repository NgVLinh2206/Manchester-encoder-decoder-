library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Khung nhan: bit start (1) + 8 bit du lieu (MSB truoc)
-- Quy uoc: bit 0 = thap->cao, bit 1 = cao->thap, duong day ranh = '1'
entity manchester_decoder is
    generic (
        CLK_FREQ  : integer := 100_000_000;
        DATA_RATE : integer := 200_000
    );
    port (
        clk        : in  std_logic;
        rst_n      : in  std_logic;
        rx_in      : in  std_logic;
        data_out   : out std_logic_vector(7 downto 0);
        data_valid : out std_logic;
        busy       : out std_logic
    );
end manchester_decoder;

architecture rtl of manchester_decoder is
    constant BIT_CLKS     : integer := CLK_FREQ / DATA_RATE;
    constant QUARTER_CLKS : integer := BIT_CLKS / 4;

    signal rx_sync   : std_logic_vector(2 downto 0) := "111";
    signal clk_cnt   : integer range 0 to BIT_CLKS - 1 := 0;
    signal bit_cnt   : integer range 0 to 8 := 8;     -- 8 = bit start
    signal shift_reg : std_logic_vector(7 downto 0) := (others => '0');
    signal active    : std_logic := '0';
    signal valid_reg : std_logic := '0';
begin
    data_out   <= shift_reg;
    data_valid <= valid_reg;
    busy       <= active;

    process(clk, rst_n)
    begin
        if rst_n = '0' then
            rx_sync   <= "111";
            clk_cnt   <= 0;
            bit_cnt   <= 8;
            shift_reg <= (others => '0');
            active    <= '0';
            valid_reg <= '0';
        elsif rising_edge(clk) then
            rx_sync   <= rx_sync(1 downto 0) & rx_in;
            valid_reg <= '0';

            if active = '0' then
                clk_cnt <= 0;
                bit_cnt <= 8;
                if rx_sync(2) = '1' and rx_sync(1) = '0' then
                    active <= '1';
                end if;
            else
                if clk_cnt = BIT_CLKS - 1 then
                    clk_cnt <= 0;
                    if bit_cnt = 8 then
                        bit_cnt <= 7;       
                    else
                        bit_cnt <= bit_cnt - 1;
                    end if;
                else
                    clk_cnt <= clk_cnt + 1;
                end if;

                if bit_cnt < 8 and clk_cnt = QUARTER_CLKS then
                    shift_reg(bit_cnt) <= not rx_sync(2);   
                    if bit_cnt = 0 then                     
                        valid_reg <= '1';
                        active    <= '0';
                    end if;
                end if;
            end if;
        end if;
    end process;
end rtl;