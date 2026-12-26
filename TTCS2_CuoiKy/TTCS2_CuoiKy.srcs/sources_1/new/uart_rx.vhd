library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity uart_rx is
    generic (
        CLK_FREQ  : integer := 100_000_000;
        BAUD_RATE : integer := 115_200
    );
    port (
        clk        : in  std_logic;
        rst_n      : in  std_logic;
        rx_serial  : in  std_logic;
        data_out   : out std_logic_vector(7 downto 0);
        data_valid : out std_logic
    );
end uart_rx;

architecture rtl of uart_rx is
    constant CLKS_PER_BIT : integer := CLK_FREQ / BAUD_RATE;

    type state_t is (IDLE, START_BIT, DATA_BITS, STOP_BIT);
    signal state     : state_t := IDLE;
    signal clk_cnt   : integer range 0 to CLKS_PER_BIT - 1 := 0;
    signal bit_idx   : integer range 0 to 7 := 0;
    signal rx_sync   : std_logic_vector(1 downto 0) := "11";
    signal data_reg  : std_logic_vector(7 downto 0) := (others => '0');
    signal valid_reg : std_logic := '0';
begin
    data_out   <= data_reg;
    data_valid <= valid_reg;

    process(clk, rst_n)
    begin
        if rst_n = '0' then
            state     <= IDLE;
            clk_cnt   <= 0;
            bit_idx   <= 0;
            rx_sync   <= "11";
            data_reg  <= (others => '0');
            valid_reg <= '0';
        elsif rising_edge(clk) then
            rx_sync   <= rx_sync(0) & rx_serial;
            valid_reg <= '0';

            case state is
                when IDLE =>
                    clk_cnt <= 0;
                    bit_idx <= 0;
                    if rx_sync(1) = '0' then
                        state <= START_BIT;
                    end if;

                when START_BIT =>
                    if clk_cnt = CLKS_PER_BIT / 2 then
                        if rx_sync(1) = '0' then
                            clk_cnt <= 0;
                            state   <= DATA_BITS;
                        else
                            state   <= IDLE;
                        end if;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;

                when DATA_BITS =>
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt           <= 0;
                        data_reg(bit_idx) <= rx_sync(1);
                        if bit_idx = 7 then
                            bit_idx <= 0;
                            state   <= STOP_BIT;
                        else
                            bit_idx <= bit_idx + 1;
                        end if;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;

                when STOP_BIT =>
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt   <= 0;
                        valid_reg <= '1';
                        state     <= IDLE;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;
            end case;
        end if;
    end process;
end rtl;