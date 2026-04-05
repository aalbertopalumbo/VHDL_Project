library IEEE;   
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity project_reti_logiche is
port (
i_clk : in std_logic;
i_rst : in std_logic;
i_start : in std_logic;
i_task_id : in std_logic_vector(5 downto 0);
i_task_priority : in std_logic_vector(1 downto 0);
i_op : in std_logic_vector(1 downto 0);
o_done : out std_logic;
o_task_id : out std_logic_vector(5 downto 0);
o_mem_addr : out std_logic_vector(15 downto 0);
i_mem_data : in std_logic_vector(7 downto 0);
o_mem_data : out std_logic_vector(7 downto 0);
o_mem_we : out std_logic;
o_mem_en : out std_logic
);
end project_reti_logiche;

architecture Behavioral of project_reti_logiche is

-- stati della macchina
    type state_type is(
        RESET,
        INIT_MEM,
        READY, 
        DONE, 
        FETCH,
        SAVE,
        CLEAR_LIST,
        READ_TASK_00, UPDATE_TASK_00,
        READ_TASK_01, SAVE_TASK_01, READ_SHIFT_01, WRITE_SHIFT_01, UPDATE_COUNT_01,
        FIND_POS_10, -- legge task in pos corrente 
        CHECK_POS_10, -- controlla la posizione 
        READ_SHIFT_10, -- legge che task spostare
        WRITE_SHIFT_10,
        INSERT_10, -- inserisce task in pos
        UPDATE_COUNT_10
        );
        
    signal next_state, current_state : state_type;
        
    signal curr_addr, next_curr_addr : unsigned(7 downto 0); 
    signal num_tasks, next_num_tasks : std_logic_vector(7 downto 0);
    
    signal insert_pos, next_insert_pos : unsigned(7 downto 0);
    signal shift_addr, next_shift_addr : unsigned(7 downto 0);
    
    signal saved_op, next_saved_op : std_logic_vector(1 downto 0);
    signal saved_task_id, next_saved_task_id : std_logic_vector(5 downto 0);
    signal saved_task_priority, next_saved_task_priority : std_logic_vector(1 downto 0);

begin
    -- gestisce il pasaggio degli stati tra corrente e prossimo quando cambia clk o reset
    state_reg: process (i_clk, i_rst)
    begin

        if i_rst = '1' then

            current_state <= RESET;
            num_tasks <= (others => '0');
            curr_addr <= (others => '0');
            insert_pos <= (others => '0');
            shift_addr <= (others => '0');
            saved_task_id <= (others => '0');
            saved_op <= (others => '0');
            saved_task_priority <= (others => '0');
            
        elsif rising_edge(i_clk) then
        
            current_state <= next_state;
            curr_addr <= next_curr_addr;
            num_tasks <= next_num_tasks;
            insert_pos <= next_insert_pos;
            shift_addr <= next_shift_addr;
            saved_task_id <= next_saved_task_id;
            saved_task_priority <= next_saved_task_priority;
            saved_op <= next_saved_op;
                         
        end if;
    end process;

    
    -- gestisce il funzionamento di ogni stato della macchina
    logic: process (
        current_state, 
        i_start,
        i_op,
        i_task_id,
        i_task_priority,
        saved_op,
        i_mem_data,
        saved_task_id,
        saved_task_priority,
        num_tasks,
        curr_addr,
        insert_pos,
        shift_addr)
        
    begin
        
        -- azzeriamo tutto allo stato di default
        next_state <= current_state;
        next_curr_addr <= curr_addr;
        next_num_tasks <= num_tasks;
        next_insert_pos <= insert_pos;
        next_shift_addr <= shift_addr;
        next_saved_op <= saved_op;
        next_saved_task_id <= saved_task_id;
        next_saved_task_priority <= saved_task_priority;
        
        o_done <= '0'; 
        o_mem_en <= '0';
        o_mem_we <= '0';
        o_mem_addr <= (others => '0'); -- qualunque sia la lunghezza mette zero
        o_mem_data <= (others => '0');
        o_task_id <= (others => '0'); 
                   
        
        case current_state is
            
            -- quando pronto guarda start
            when READY => 
                if i_start = '1' then
                
                    next_saved_op <= i_op;
                    next_saved_task_id <= i_task_id;
                    next_saved_task_priority <= i_task_priority;
                
                -- operazione 11

                    if i_op = "11" then
                        next_state <= CLEAR_LIST;
                    else
                        next_state <= FETCH;
                    end if;
                else 
                    next_state <= READY;
                end if;
                
            when CLEAR_LIST =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= (others => '0');
                o_mem_data <= (others => '0');
                next_state <= DONE;
                    
            when RESET =>
                o_done <= '1'; 
                next_state <= INIT_MEM;

            when INIT_MEM =>
                o_done <= '1';
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= (others => '0');
                o_mem_data <= (others => '0');
                next_state <= DONE;
                
            -- aspetta che start vada a zero per ready
            when DONE =>
                o_done <= '1';
                o_task_id <= saved_task_id;

                if i_start = '1' then
                    next_state <= DONE;
                else
                    next_state <= READY;
                end if;
                
            -- legge cella zero e aspetta il risultato    
            when FETCH =>
                o_mem_addr <= (others => '0');
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= SAVE;
                
            when SAVE =>
            
                next_num_tasks <= i_mem_data;
                next_curr_addr <= to_unsigned(1, 8);
            
                if saved_op = "00" then 
                    if unsigned(i_mem_data) = 0 then
                        next_state <= DONE;
                    else
                        next_state <= READ_TASK_00;
                    end if;

                elsif saved_op = "01" then
                    if unsigned(i_mem_data) = 0 then
                        -- lista vuota
                        next_saved_task_id <= (others => '0');
                        next_state <= DONE;
                    else
                        next_state <= READ_TASK_01;
                    end if;

                elsif saved_op = "10" then
                    if unsigned(i_mem_data) = 0 then
                        next_insert_pos <= to_unsigned(1, 8);
                        next_state <= INSERT_10;
                    else
                        next_curr_addr <= to_unsigned(1, 8);
                        next_state <= FIND_POS_10;
                    end if;

                else
                    next_state <= DONE;
                end if;

        -- operazione 00

            when READ_TASK_00 =>
                o_mem_addr <= std_logic_vector(resize(curr_addr, 16));
                -- leggo
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= UPDATE_TASK_00;

            when UPDATE_TASK_00 =>
                -- scrivo
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= std_logic_vector(resize(curr_addr, 16));
                
                -- priorita gia massima
                if i_mem_data(1 downto 0) = "11" then
                    o_mem_data <= i_mem_data;

                else
                    -- Concatenazione tra ID e priorita
                    o_mem_data <= i_mem_data(7 downto 2) & 
                                  std_logic_vector(unsigned(i_mem_data(1 downto 0)) + 1);
                end if;
                
                -- condizione di uscita dal ciclo
                if curr_addr = unsigned(num_tasks) then
                
                    next_state <= DONE;
                else
                    -- ho ancora task da decrementare
                    next_curr_addr <= curr_addr + 1;
                    next_state <= READ_TASK_00;
                end if;

        -- operazione 01
                
            --  rimuovo il primo task
            when READ_TASK_01 =>
                o_mem_addr <= std_logic_vector(to_unsigned(1, 16));
                -- leggo
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= SAVE_TASK_01;
                
            when SAVE_TASK_01 =>
                next_saved_task_id <= i_mem_data(7 downto 2);
                if unsigned(num_tasks) = 1 then
                    -- caso un solo task
                    next_state <= UPDATE_COUNT_01;
                else
                    -- ci sono altri task
                    next_curr_addr <= to_unsigned(2, 8);
                    next_state <= READ_SHIFT_01;
                end if;

            -- shift dei task
            when READ_SHIFT_01 =>
                o_mem_addr <= std_logic_vector(resize(curr_addr, 16));
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= WRITE_SHIFT_01;

            when WRITE_SHIFT_01 =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= std_logic_vector(resize(curr_addr - 1, 16)); 
                o_mem_data <= i_mem_data;
                
                if curr_addr = unsigned(num_tasks) then
                    -- fine shift
                    next_state <= UPDATE_COUNT_01;
                else
                    -- prossimo task
                    next_curr_addr <= curr_addr + 1;
                    next_state <= READ_SHIFT_01;
                end if;

            -- aggiorno numero di task
            when UPDATE_COUNT_01 =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= (others => '0');
                o_mem_data <= std_logic_vector(unsigned(num_tasks) - 1);
                next_state <= DONE;
            

        --operazione 10

            when FIND_POS_10 =>
                o_mem_addr <= std_logic_vector(resize(curr_addr, 16));
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= CHECK_POS_10;
                
            when CHECK_POS_10 =>
                -- posizione giusta
                if unsigned(i_mem_data(1 downto 0)) > unsigned(saved_task_priority) then
                    --trova posizione
                    next_insert_pos <= curr_addr;
                    next_shift_addr <= unsigned(num_tasks);
                    next_state <= READ_SHIFT_10;
                    
                else
                    if curr_addr = unsigned(num_tasks) then
                        next_insert_pos <= curr_addr + 1;
                        next_state <= INSERT_10; -- siamo in fondo
                    else
                        next_curr_addr <= curr_addr + 1;
                        next_state <= FIND_POS_10;
                    end if;
                end if;
                
            -- inserisce
            when INSERT_10 =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= std_logic_vector(resize(insert_pos, 16));
                
                o_mem_data <= saved_task_id & saved_task_priority;
                next_state <= UPDATE_COUNT_10;
                
            -- shift a destra, leggo il task
            when READ_SHIFT_10 =>
                o_mem_addr <= std_logic_vector(resize(shift_addr, 16));
                o_mem_en <= '1';
                o_mem_we <= '0';
                next_state <= WRITE_SHIFT_10;
            
            -- scrive il task in posizione giusta
            when WRITE_SHIFT_10 =>
            o_mem_en <= '1';
            o_mem_we <= '1';
            o_mem_addr <= std_logic_vector(resize(shift_addr + 1, 16));
            o_mem_data <= i_mem_data;
            if shift_addr = insert_pos then
                next_state <= INSERT_10;
            else
                next_shift_addr <= shift_addr - 1;
                next_state <= READ_SHIFT_10;
            end if;
            
            -- aggiorno numtask
            when UPDATE_COUNT_10 =>
                o_mem_en <= '1';
                o_mem_we <= '1';
                o_mem_addr <= (others => '0');
                o_mem_data <= std_logic_vector(unsigned(num_tasks) + 1);
                next_state <= DONE;
                
            when others =>
                next_state <= RESET;
            
        end case;
    end process;

end Behavioral;