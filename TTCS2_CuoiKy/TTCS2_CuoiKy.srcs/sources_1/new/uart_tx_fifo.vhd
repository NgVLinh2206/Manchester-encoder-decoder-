library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- UART TX co FIFO 16 byte: nhan byte bat cu luc nao (data_valid), phat lan luot
entity uart_tx_fifo is
    generic (
        CLK_FREQ  : integer := 100_000_000;
        BAUD_RATE : integer := 115_200
    );
    port (
        clk        : in  std_logic;
        rst_n      : in  std_logic;
        data_in    : in  std_logic_vector(7 downto 0);
        data_valid : in  std_logic;
        tx_serial  : out std_logic;
        busy       : out std_logic
    );
end uart_tx_fifo;

architecture rtl of uart_tx_fifo is
    constant CLKS_PER_BIT : integer := CLK_FREQ / BAUD_RATE;

    type fifo_t  is array (0 to 15) of std_logic_vector(7 downto 0);
    type state_t is (IDLE, START_BIT, DATA_BITS, STOP_BIT);

    signal fifo     : fifo_t := (others => (others => '0'));
    signal wr_ptr   : integer range 0 to 15 := 0;
    signal rd_ptr   : integer range 0 to 15 := 0;
    signal count    : integer range 0 to 16 := 0;
    signal push     : std_logic;
    signal pop      : std_logic;

    signal state    : state_t := IDLE;
    signal clk_cnt  : integer range 0 to CLKS_PER_BIT - 1 := 0;
    signal bit_idx  : integer range 0 to 7 := 0;
    signal data_reg : std_logic_vector(7 downto 0) := (others => '0');
    signal tx_reg   : std_logic := '1';
begin
    tx_serial <= tx_reg;
    busy      <= '0' when (state = IDLE and count = 0) else '1';
    push      <= '1' when (data_valid = '1' and count < 16) else '0';
    pop       <= '1' when (state = IDLE and count /= 0) else '0';

    process(clk, rst_n)
    begin
        if rst_n = '0' then
            wr_ptr   <= 0;
            rd_ptr   <= 0;
            count    <= 0;
            state    <= IDLE;
            clk_cnt  <= 0;
            bit_idx  <= 0;
            data_reg <= (others => '0');
            tx_reg   <= '1';
        elsif rising_edge(clk) then
            -- FIFO
            if push = '1' then
                fifo(wr_ptr) <= data_in;
                wr_ptr       <= (wr_ptr + 1) mod 16;
            end if;
            if pop = '1' then
                rd_ptr <= (rd_ptr + 1) mod 16;
            end if;
            if push = '1' and pop = '0' then
                count <= count + 1;
            elsif push = '0' and pop = '1' then
                count <= count - 1;
            end if;

            -- UART TX (giong uart_tx)
            case state is
                when IDLE =>
                    tx_reg  <= '1';
                    clk_cnt <= 0;
                    bit_idx <= 0;
                    if pop = '1' then
                        data_reg <= fifo(rd_ptr);
                        tx_reg   <= '0';
                        state    <= START_BIT;
                    end if;

                when START_BIT =>
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt <= 0;
                        tx_reg  <= data_reg(0);
                        state   <= DATA_BITS;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;

                when DATA_BITS =>
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt <= 0;
                        if bit_idx = 7 then
                            tx_reg <= '1';
                            state  <= STOP_BIT;
                        else
                            bit_idx <= bit_idx + 1;
                            tx_reg  <= data_reg(bit_idx + 1);
                        end if;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;

                when STOP_BIT =>
                    if clk_cnt = CLKS_PER_BIT - 1 then
                        clk_cnt <= 0;
                        state   <= IDLE;
                    else
                        clk_cnt <= clk_cnt + 1;
                    end if;
            end case;
        end if;
    end process;
end rtl;