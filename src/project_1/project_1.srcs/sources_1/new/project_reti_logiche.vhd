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
    type state_type is(RESET, READY, DONE);
    signal next_state, current_state : state_type;

begin

    -- gestisce il pasaggio degli stati tra corrente e prossimo
    state_reg: process (i_clk, i_rst)
    begin
        if i_rst = '1' then
            current_state <= RESET;
        elsif rising_edge(i_clk) then
            current_state <= next_state;
        end if;
    end process;
        
    
    -- processo azionato dalla variazione di clk o rst
    logic: process (current_state, i_start)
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
            
            when READY => 
                if i_start = '1' then
                    -- fa calcoli da aggiungere
                    next_state <= DONE;
                end if;
            
            -- va agginto il case done e il case reset
        
        end case;
    end process;
            


end Behavioral;
