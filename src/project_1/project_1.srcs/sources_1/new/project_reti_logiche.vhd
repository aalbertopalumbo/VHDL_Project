----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 08.02.2026 17:45:06
-- Design Name: 
-- Module Name: project_reti_logiche - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;


-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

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
    type state_type is(RESET, READY, DONE, FETCH, WAIT_MEM, SAVE);
    signal next_state, current_state : state_type;
    signal num_tasks : std_logic_vector(7 downto 0);

begin

    -- gestisce il pasaggio degli stati tra corrente e prossimo
    state_reg: process (i_clk, i_rst)
    begin
        if i_rst = '1' then
            current_state <= RESET;
            num_tasks <= (others => '0');
        elsif rising_edge(i_clk) then
            current_state <= next_state;
            
            -- DA AGGIUNGERE IL FETCH ECCETERA
            
            
        end if;
    end process;
        
    
    -- processo azionato dalla variazione di clk o rst
    logic: process (
        current_state, 
        i_start,
        i_op,
        i_mem_data,
        i_task_id,
        i_task_priority,
        num_tasks)
        
    begin
        
        -- azzeriamo tutto e stato di default
        next_state <= current_state;
        
        o_done <= '0'; 
        o_mem_en <= '0';
        o_mem_we <= '0';
        o_mem_addr <= (others => '0'); -- qualunque sia la lunghezza mette zero
        o_mem_data <= (others => '0');
        o_task_id <= (others => '0'); 
                   
        
        case current_state is
            
            -- quando è pronto guarda start
            when READY => 
                if i_start = '1' then
                    next_state <= FETCH;
                else 
                    next_state <= READY;
                end if;
                    
            when RESET =>
                o_done <= '1'; 
                o_mem_en <= '1';
                o_mem_we <= '1';
                next_state <= READY;
            
            -- aspetta che start vada a zero per ready
            when DONE =>
                o_done <= '1';
                if i_start = '1' then
                    next_state <= DONE;
                else
                    next_state <= READY;
                end if;
                
            -- legge cella zero e aspetta il risultato    
            when FETCH =>
                o_mem_addr <= (others => '0');
                o_mem_en <= '1';
                next_state <= WAIT_MEM;
            
            when WAIT_MEM =>
                o_mem_en <= '1';
                next_state <= SAVE;
                
            when SAVE =>
                next_state <= DONE;

                
        
        end case;
    end process;
            


end Behavioral;
