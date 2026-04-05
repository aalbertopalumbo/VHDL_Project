library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity project_tb_stress is
end project_tb_stress;

architecture behavior of project_tb_stress is

    constant CLOCK_PERIOD : time := 20 ns;
    
    -- Segnali per la UUT (Unit Under Test)
    signal tb_clk           : std_logic := '0';
    signal tb_rst           : std_logic := '0';
    signal tb_start         : std_logic := '0';
    signal tb_task_id       : std_logic_vector(5 downto 0) := (others => '0');
    signal tb_task_priority : std_logic_vector(1 downto 0) := (others => '0');
    signal tb_op            : std_logic_vector(1 downto 0) := (others => '0');
    
    signal tb_done          : std_logic;
    signal tb_o_task_id     : std_logic_vector(5 downto 0);
    
    -- Segnali interfaccia Memoria
    signal tb_mem_addr      : std_logic_vector(15 downto 0);
    signal tb_i_mem_data    : std_logic_vector(7 downto 0);
    signal tb_o_mem_data    : std_logic_vector(7 downto 0);
    signal tb_mem_we        : std_logic;
    signal tb_mem_en        : std_logic;

    -- Memoria RAM
    type ram_type is array (0 to 255) of std_logic_vector(7 downto 0);
    signal RAM : ram_type := (others => x"00");

    -- Componente da testare
    component project_reti_logiche is
        port (
            i_clk           : in std_logic;
            i_rst           : in std_logic;
            i_start         : in std_logic;
            i_task_id       : in std_logic_vector(5 downto 0);
            i_task_priority : in std_logic_vector(1 downto 0);
            i_op            : in std_logic_vector(1 downto 0);
            o_done          : out std_logic;
            o_task_id       : out std_logic_vector(5 downto 0);
            o_mem_addr      : out std_logic_vector(15 downto 0);
            i_mem_data      : in std_logic_vector(7 downto 0);
            o_mem_data      : out std_logic_vector(7 downto 0);
            o_mem_we        : out std_logic;
            o_mem_en        : out std_logic
        );
    end component;

begin

    -- Istanziazione del modulo
    UUT : project_reti_logiche
    port map(
        i_clk           => tb_clk,
        i_rst           => tb_rst,
        i_start         => tb_start,
        i_task_id       => tb_task_id,
        i_task_priority => tb_task_priority,
        i_op            => tb_op,
        o_done          => tb_done,
        o_task_id       => tb_o_task_id,
        o_mem_addr      => tb_mem_addr,
        i_mem_data      => tb_i_mem_data,
        o_mem_data      => tb_o_mem_data,
        o_mem_we        => tb_mem_we,
        o_mem_en        => tb_mem_en
    );

    -- Generazione del Clock
    tb_clk <= not tb_clk after CLOCK_PERIOD / 2;

    -- Processo di simulazione della RAM (con 1 ciclo di latenza come da slide e testbench ufficiale)
    MEM_PROCESS : process (tb_clk)
    begin
        if rising_edge(tb_clk) then
            if tb_mem_en = '1' then
                if tb_mem_we = '1' then
                    RAM(to_integer(unsigned(tb_mem_addr))) <= tb_o_mem_data after 1 ns;
                    tb_i_mem_data <= tb_o_mem_data after 1 ns; -- Comportamento write-first
                else
                    tb_i_mem_data <= RAM(to_integer(unsigned(tb_mem_addr))) after 1 ns;
                end if;
            end if;
        end if;
    end process;

    -- Processo principale di Stimolo con DEBUG AVANZATO
    STIMULUS_PROCESS : process
    begin
        report "=====================================================";
        report "  INIZIO SIMULAZIONE: TEST STRESS E CASI LIMITE";
        report "=====================================================";

        -- 1. FASE DI RESET
        report "[FASE 1] -> Inizio procedura di RESET asincrono...";
        wait for 50 ns;
        tb_rst <= '1';
        wait for 100 ns;
        
        assert (tb_done = '1') report "ERRORE CRITICO: o_done non e' 1 durante il reset!" severity failure;
        report "DEBUG: Reset alto, o_done = 1 (Corretto). Abbasso il reset e attendo l'inizializzazione...";
        
        tb_rst <= '0';
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);

        report "DEBUG: Inizializzazione completata. Controllo la memoria RAM(0)...";
        assert RAM(0) = "00000000" report "ERRORE CRITICO: La RAM all'indirizzo 0 non e' stata azzerata!" severity failure;
        report "[FASE 1] PASSATA: Reset completato. RAM(0) = " & integer'image(to_integer(unsigned(RAM(0))));
        report "-----------------------------------------------------";

        -- 2. FASE DI STRESS (Inserimento di 63 Task)
        report "[FASE 2] -> Inizio Inserimento massivo di 63 task (OP 10)...";
        for i in 1 to 63 loop
            tb_op            <= "10";
            tb_task_id       <= std_logic_vector(to_unsigned(i, 6));
            tb_task_priority <= std_logic_vector(to_unsigned(i mod 4, 2)); 
            
            tb_start <= '1';
            wait until rising_edge(tb_done);
            tb_start <= '0';
            wait until falling_edge(tb_done);
            wait until falling_edge(tb_clk);
            
            -- Feedback periodico nella console ogni 16 task inseriti
            if (i mod 16 = 0) then
                report "DEBUG: Inseriti " & integer'image(i) & " task finora. RAM(0) attuale = " & integer'image(to_integer(unsigned(RAM(0))));
            end if;
        end loop;

        report "DEBUG: Ciclo di inserimento terminato. Controllo il numero totale di task in memoria...";
        assert to_integer(unsigned(RAM(0))) = 63 
            report "ERRORE: RAM(0) non contiene 63. Contiene: " & integer'image(to_integer(unsigned(RAM(0)))) severity failure;
        report "[FASE 2] PASSATA: 63 task inseriti con successo. La FSM gestisce correttamente lo stress test.";
        report "-----------------------------------------------------";

        -- 3. FASE CLEAR LIST (OP 11)
        report "[FASE 3] -> Inizio svuotamento totale della lista (OP 11)...";
        tb_op      <= "11";
        tb_start   <= '1';
        wait until rising_edge(tb_done);
        tb_start   <= '0';
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);

        report "DEBUG: Elaborazione OP 11 terminata. Controllo la memoria RAM(0)...";
        assert to_integer(unsigned(RAM(0))) = 0 
            report "ERRORE: RAM(0) non e' 0 dopo la Clear List!" severity failure;
        report "[FASE 3] PASSATA: Lista azzerata istantaneamente. RAM(0) = " & integer'image(to_integer(unsigned(RAM(0))));
        report "-----------------------------------------------------";

        -- 4. FASE LIMITE (Pop da lista vuota, OP 01)
        report "[FASE 4] -> Estrazione da Lista Vuota (OP 01)...";
        tb_op      <= "01";
        tb_start   <= '1';
        
        wait until rising_edge(tb_done);
        report "DEBUG: o_done e' andato alto. Leggo il valore restituito in o_task_id...";
        
        -- Stampa il valore effettivamente restituito prima di fare l'assert
        report "DEBUG: o_task_id letto = " & integer'image(to_integer(unsigned(tb_o_task_id)));
        
        assert tb_o_task_id = "000000" 
            report "ERRORE: Estratto Task ID diverso da 0 su lista vuota!" severity failure;
            
        tb_start   <= '0';
        wait until falling_edge(tb_done);
        wait until falling_edge(tb_clk);
        report "[FASE 4] PASSATA: La FSM ha restituito correttamente l'ID 000000 (errore) per lista vuota.";
        report "-----------------------------------------------------";

        -- FINE DELLA SIMULAZIONE
        report "=====================================================";
        report "  VITTORIA! SIMULAZIONE COMPLETATA CON SUCCESSO!";
        report "=====================================================";
        wait;
    end process;

end behavior;