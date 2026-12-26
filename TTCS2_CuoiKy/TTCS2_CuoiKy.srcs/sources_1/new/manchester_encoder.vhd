library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Khung phat: bit start (1) + 8 bit du lieu (MSB truoc)
-- Quy uoc: bit 0 = thap->cao, bit 1 = cao->thap, duong day ranh = '1'
entity manchester_encoder is
    generic (
        CLK_FREQ  : integer := 100_000_000;
        DATA_RATE : integer := 200_000
    );
    port (
        clk            : in  std_logic;
        rst_n          : in  std_logic;
        data_in        : in  std_logic_vector(7 downto 0);
        data_valid     : in  std_logic;
        manchester_out : out std_logic;
        busy           : out std_logic
    );
end manchester_encoder;

architecture rtl of manchester_encoder is
    constant HALF_BIT_CLKS : integer := CLK_FREQ / (2 * DATA_RATE);

    type state_type is (IDLE, FIRST_HALF, SECOND_HALF);
    signal state : state_type := IDLE;

    signal clk_cnt   : integer range 0 to HALF_BIT_CLKS - 1 := 0;
    signal bit_idx   : integer range 0 to 8 := 8;
    signal frame_reg : std_logic_vector(8 downto 0) := (others => '0');  -- bit 8 = start ('1')
    signal tx_reg    : std_logic := '1';
begin
    manchester_out <= tx_reg;
    busy           <= '0' when state = IDLE else '1';

    process(clk, rst_n)
    begin
        if rst_n = '0' then
            state     <= IDLE;
            clk_cnt   <= 0;
            bit_idx   <= 8;
            frame_reg <= (others => '0');
            tx_reg    <= '1';
        elsif rising_edge(clk) then
            case state is
                when IDLE =>
                    clk_cnt <= 0;
                    tx_reg  <= '1';
                    if data_valid = '1' then
                        frame_reg <= '1' & data_in;
                        bit_idx   <= 8;
                        state     <= FIRST_HALF;      -- nua dau bit start = '1' = muc ranh
                    end if;

                when FIRST_HALF =>
                    if clk_cnt = HALF_BIT_CLKS - 1 then
                        clk_cnt <= 0;
                        tx_reg  <= not tx_reg;        -- chuyen muc o giua bit
                        state   <= SECOND_HALF;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;

                when SECOND_HALF =>
                    if clk_cnt = HALF_BIT_CLKS - 1 then
                        clk_cnt <= 0;
                        if bit_idx = 0 then
                            tx_reg <= '1';
                            state  <= IDLE;
                        else
                            bit_idx <= bit_idx - 1;
                            tx_reg  <= frame_reg(bit_idx - 1);   -- nua dau = gia tri bit
                            state   <= FIRST_HALF;
                        end if;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;
            end case;
        end if;
    end process;
end rtl;