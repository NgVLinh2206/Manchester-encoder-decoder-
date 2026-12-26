library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_system is
end tb_system;

architecture sim of tb_system is
    constant BIT_T : time := 1 sec / 115_200;    -- 1 bit UART (~8.68 us)

    type byte_arr_t is array (0 to 4) of std_logic_vector(7 downto 0);
    constant HELLO : byte_arr_t := (x"48", x"45", x"4C", x"4C", x"4F");

    signal clk       : std_logic := '0';
    signal rst_n     : std_logic := '0';
    signal rx_serial : std_logic := '1';         -- PC -> FPGA
    signal tx_serial : std_logic;                -- FPGA -> PC
    signal man_line  : std_logic;                -- duong Manchester
    signal urx_data  : std_logic_vector(7 downto 0);
    signal urx_valid : std_logic;
    signal dec_data  : std_logic_vector(7 downto 0);
    signal dec_valid : std_logic;
begin
    clk <= not clk after 5 ns;                   -- 100 MHz

    u_rx : entity work.uart_rx
        port map (clk => clk, rst_n => rst_n, rx_serial => rx_serial,
                  data_out => urx_data, data_valid => urx_valid);

    u_enc : entity work.manchester_encoder
        port map (clk => clk, rst_n => rst_n, data_in => urx_data, data_valid => urx_valid,
                  manchester_out => man_line, busy => open);

    u_dec : entity work.manchester_decoder
        port map (clk => clk, rst_n => rst_n, rx_in => man_line,
                  data_out => dec_data, data_valid => dec_valid, busy => open);

    u_tx : entity work.uart_tx_fifo
        port map (clk => clk, rst_n => rst_n, data_in => dec_data, data_valid => dec_valid,
                  tx_serial => tx_serial, busy => open);

    -- Gui HELLO vao rx_serial, cac byte lien tiep nhau
    stim_proc : process
    begin
        wait for 100 ns;
        rst_n <= '1';
        wait for 1 us;
        for i in HELLO'range loop
            rx_serial <= '0'; wait for BIT_T;                    -- start
            for k in 0 to 7 loop
                rx_serial <= HELLO(i)(k); wait for BIT_T;        -- 8 bit, LSB truoc
            end loop;
            rx_serial <= '1'; wait for BIT_T;                    -- stop
        end loop;
        wait;
    end process;

    -- Doc lai tx_serial, so tung ky tu voi HELLO
    check_proc : process
        variable b : std_logic_vector(7 downto 0);
    begin
        for i in HELLO'range loop
            wait until tx_serial = '0';                          -- start bit
            wait for BIT_T * 3 / 2;                              -- giua bit 0
            for k in 0 to 7 loop
                b(k) := tx_serial;
                wait for BIT_T;
            end loop;
            assert b = HELLO(i) report "SAI o ky tu thu " & integer'image(i) severity error;
        end loop;
        report "HELLO OK";
        wait;
    end process;
end sim;