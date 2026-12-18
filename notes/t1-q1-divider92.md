# T1 Q1 second divider prediction: UART_DIVIDER = 92

## First measurement (UART_DIVIDER = 46)

`strings` with CONSOLE_UART=1: cycles=116845 instret=116845.

## Prediction for UART_DIVIDER = 92

- cycles ≈ **223,565**
- instret ≈ **223,565**（還是等於 cycles）

## Derivation

1. 假設 cycles ≈ 232 個字 × 10 bit × divider + 固定部分。
2. 用 divider 46 的量測算固定部分：116,845 − 232 × 10 × 46 = 116,845 − 106,720 = 10,125。
3. divider 92：232 × 10 × 92 + 10,125 = 213,440 + 10,125 = 223,565。
4. divider 變兩倍，UART 送一個字從 460 變成 920 cycle，`uart_putc` 的 `while`
   繞圈圈讀 STATUS 的時間也跟著變兩倍；跟 UART 無關的 10,125 不變。
5. `uart_putc` 一樣先讀 STATUS 等 TX_READY 才寫 TXDATA，CPU 硬體不會卡住，
   所以 cycles 還是等於 instret。
