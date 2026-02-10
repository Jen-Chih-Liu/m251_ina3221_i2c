/**************************************************************************//**
 * @file     main.c
 * @version  V0.10
 * @brief    Show how to set GPIO pin mode and use pin data input/output control.
 *
 * SPDX-License-Identifier: Apache-2.0
 * @copyright (C) 2019 Nuvoton Technology Corp. All rights reserved.
 ******************************************************************************/
#include "stdio.h"
#include "NuMicro.h"
#include "eeprom_sim.h"

/* M251 64KB Flash = 0x00000 ~ 0x10000 
   EEPROM_1 (5KB): 0xD800 ~ 0xEC00 
   EEPROM_2 (5KB): 0xEC00 ~ 0x10000 
*/

#define FLASH_END_ADDR      0x10000
#define EEPROM_BLOCK_SIZE   (5 * 1024) 
#define EEPROM_PAGES        10         

#define EEPROM_2_BASE       (FLASH_END_ADDR - EEPROM_BLOCK_SIZE)        // 0xEC00
#define EEPROM_1_BASE       (EEPROM_2_BASE - EEPROM_BLOCK_SIZE)         // 0xD800

#define USER_DATA_SIZE      200 

EEPROM_Ctx_T eeprom_system;
EEPROM_Ctx_T eeprom_user;

/* ?????? */
void Assert_Test(const char* test_name, uint32_t condition) {
    if (condition) {
        printf("[%s] PASS\n", test_name);
    } else {
        printf("[%s] FAIL !!!\n", test_name);
        while(1); // ????,??
    }
}

void SYS_Init(void)
{

    /*---------------------------------------------------------------------------------------------------------*/
    /* Init System Clock                                                                                       */
    /*---------------------------------------------------------------------------------------------------------*/

    /* Enable HIRC clock (Internal RC 48 MHz) */
    CLK_EnableXtalRC(CLK_PWRCTL_HIRCEN_Msk);

    /* Wait for HIRC clock ready */
    CLK_WaitClockReady(CLK_STATUS_HIRCSTB_Msk);

    /* Select HCLK clock source as HIRC and and HCLK clock divider as 1 */
    CLK_SetHCLK(CLK_CLKSEL0_HCLKSEL_HIRC, CLK_CLKDIV0_HCLK(1));

    /* Enable UART module clock */
    CLK_EnableModuleClock(UART0_MODULE);
    CLK_EnableModuleClock(GPB_MODULE);
    CLK_EnableModuleClock(GPC_MODULE);

    /* Select UART module clock source as HIRC and UART module clock divider as 1 */
    CLK_SetModuleClock(UART0_MODULE, CLK_CLKSEL1_UART0SEL_HIRC, CLK_CLKDIV0_UART0(1));

    /*---------------------------------------------------------------------------------------------------------*/
    /* Init I/O Multi-function                                                                                 */
    /*---------------------------------------------------------------------------------------------------------*/
    Uart0DefaultMPF();

}

void UART0_Init()
{
    /*---------------------------------------------------------------------------------------------------------*/
    /* Init UART                                                                                               */
    /*---------------------------------------------------------------------------------------------------------*/
    /* Reset UART module */
    SYS_ResetModule(UART0_RST);

    /* Configure UART0 and set UART0 baud rate */
    UART_Open(UART0, 115200);
}

/* ?? 1: ?????? */
void Test_Basic_RW(void)
{
    printf("\n--- Test 1: Basic Read/Write ---\n");
    uint8_t read_val;
    
    // ?? System ?
    Write_Data(&eeprom_system, 10, 0x55);
    Read_Data(&eeprom_system, 10, &read_val);
    Assert_Test("Sys Write 0x55", read_val == 0x55);
    
    Write_Data(&eeprom_system, 10, 0xAA);
    Read_Data(&eeprom_system, 10, &read_val);
    Assert_Test("Sys Update 0xAA", read_val == 0xAA);
    
    // ?? User ?
    Write_Data(&eeprom_user, 20, 0x12);
    Read_Data(&eeprom_user, 20, &read_val);
    Assert_Test("User Write 0x12", read_val == 0x12);
}

/* ?? 2: ????? (?????????) */
void Test_Independence(void)
{
    printf("\n--- Test 2: Independence Check ---\n");
    uint8_t val1, val2;
    uint8_t idx = 50; // ???????
    
    Write_Data(&eeprom_system, idx, 0xA1);
    Write_Data(&eeprom_user,   idx, 0xB2);
    
    Read_Data(&eeprom_system, idx, &val1);
    Read_Data(&eeprom_user,   idx, &val2);
    
    printf("Sys[%d]=0x%X, User[%d]=0x%X\n", idx, val1, idx, val2);
    
    Assert_Test("Independence", (val1 == 0xA1) && (val2 == 0xB2));
}

/* ?? 3: ???? */
void Test_Boundary(void)
{
    printf("\n--- Test 3: Boundary Check ---\n");
    uint8_t val;
    uint32_t ret;
    
    // ???? 0
    Write_Data(&eeprom_system, 0, 0x01);
    Read_Data(&eeprom_system, 0, &val);
    Assert_Test("Index 0", val == 0x01);
    
    // ?????? (199)
    Write_Data(&eeprom_system, USER_DATA_SIZE - 1, 0xFE);
    Read_Data(&eeprom_system, USER_DATA_SIZE - 1, &val);
    Assert_Test("Index Max", val == 0xFE);
    
    // ???? (200) - ???????
    ret = Write_Data(&eeprom_system, USER_DATA_SIZE, 0xFF);
    Assert_Test("Index Overflow Protection", ret == Err_ErrorIndex);
}

/* ?? 4: ?????? (??!) */
void Test_Page_Swap_Stress(void)
{
    printf("\n--- Test 4: Page Swap Stress Test (Takes time...) ---\n");
    uint8_t read_val;
    uint16_t initial_cycle, current_cycle;
    int i;
    
    /* ??:??????????
       M251 Flash Page = 512 bytes.
       ?????? 2~4 bytes (? alignment ??)?
       ?? 250 ?????????? Page ??? Manage_Next_Page?
    */
    
    initial_cycle = Get_Cycle_Counter(&eeprom_user);
    printf("Initial Cycle Count: %d\n", initial_cycle);
    
    // ?? 300 ?,??? 0 ??? 255 ???
    for(i = 0; i < 300; i++)
    {
        Write_Data(&eeprom_user, 100, (uint8_t)(i % 256));
        
        if(i % 50 == 0) printf("."); // ???
    }
    printf("\n");
    
    // 1. ????????????
    Read_Data(&eeprom_user, 100, &read_val);
    printf("Last Write Value: %d, Read Value: %d\n", (299 % 256), read_val);
    Assert_Test("Data Integrity after Swap", read_val == (uint8_t)(299 % 256));
    
    // 2. ????????? (Cycle Count ?????????? Cursor ??)
    // ?:?????????????,???????,??? 300 ?????????
    current_cycle = Get_Cycle_Counter(&eeprom_user);
    printf("Final Cycle Count: %d\n", current_cycle);
    
    // ??????? cycle ??,?????????,??????????
}

/*---------------------------------------------------------------------------------------------------------*/
/*  Main Function                                                                                          */
/*---------------------------------------------------------------------------------------------------------*/
int main(void)
{
	 uint32_t ret;
    /* Unlock protected registers */
    SYS_UnlockReg();

    /* Init System, peripheral clock and multi-function I/O */
    SYS_Init();

    /* Lock protected registers */
    SYS_LockReg();

    /* Init UART0 for printf */
    UART0_Init();

 
        printf("\n\nCPU @ %u Hz\n", SystemCoreClock);
        printf("Build: %s %s\n", __DATE__, __TIME__);
        printf("Dual EEPROM Emulation Test Suite\n");
    ret = Init_EEPROM(&eeprom_system, EEPROM_1_BASE, USER_DATA_SIZE, EEPROM_PAGES);
    Assert_Test("Init Sys", ret == 0);

    printf("Init User EEPROM...");
    ret = Init_EEPROM(&eeprom_user, EEPROM_2_BASE, USER_DATA_SIZE, EEPROM_PAGES);
    Assert_Test("Init User", ret == 0);

    // --- ?????? ---
    Test_Basic_RW();
    Test_Independence();
    Test_Boundary();
    Test_Page_Swap_Stress();

    printf("\nAll Tests Completed.\n");

    while (1);

}
