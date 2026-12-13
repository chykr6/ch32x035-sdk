/* SPDX-License-Identifier: MIT */
#include "ch32x035.h"

/* Exercise the startup copy and, in the split layout, reserved SRAM. */
#ifdef EXAMPLE_PIOC
__attribute__((section(".pixel_pioc"))) static volatile uint32_t sample;
#else
static volatile uint32_t sample;
#endif

__attribute__((section(".ramfunc"), noinline))
static void record_sample(PWR_VDD voltage)
{
    sample = (uint32_t)voltage;
}

int main(void)
{
    /* startup_ch32x035.S has already called SystemInit(). */
    SystemCoreClockUpdate();
#ifdef EXAMPLE_PIOC
    RCC_AHBPeriphClockCmd(RCC_AHBPeriph_IO2W, ENABLE);
#endif
    record_sample(PWR_VDD_SupplyVoltage());

    RCC_APB2PeriphClockCmd(RCC_APB2Periph_GPIOA, ENABLE);
    GPIO_InitTypeDef input = {
        .GPIO_Pin = GPIO_Pin_0,
        .GPIO_Mode = GPIO_Mode_IN_FLOATING,
    };
    GPIO_Init(GPIOA, &input);
    for (;;) {}
}
