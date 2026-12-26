---
title: "星海信局的火漆印：CRC-16/MODBUS 校验手记"
date: 2026-12-26
draft: false
summary: "星海信局的每封信都要盖一枚火漆印：借 CRC-16/MODBUS 看懂通信校验的参数、查表法与收信验印流程。"
description: "一篇把奇幻星海信局和嵌入式 CRC-16/MODBUS 校验结合起来的魔法手记，含可直接运行的 C 代码与测试向量。"
tags: ["嵌入式", "C语言", "CRC16", "MODBUS", "通信校验", "魔法手记"]
categories: ["魔法手记"]
cover:
    image: "images/cover-crc16-star-seal.jpg"
    alt: "星海信局阁楼里，戴圆框眼镜的小猫头鹰用黄铜火漆印章给发光的星纹信笺盖印，桌上摆着信卷、齿轮与水晶校验珠，窗外是满月与云海星桥"
    caption: "星海信局：每一封信，都要盖一枚会验真的火漆印"
    responsiveImages: false
ShowToc: true
TocOpen: false
ShowReadingTime: true
ShowWordCount: true
---

星海信局有一条规矩：信可以写得潦草，但封口处必须盖一枚火漆印。

流星风会把信笺吹缺角，星尘也会悄悄吞掉一两个字符。收信人拆信前，先把整段字重新算一遍，若与火漆印上的印记一致，才说明这封信完整地走完了星桥。

> 校验不是锁，是封条：它不阻止别人读信，只让收信人知道信有没有在路上缺一角。

嵌入式通信里的 CRC（循环冗余校验）就是这枚火漆印。今天以最常用的 **CRC-16/MODBUS** 为例，把参数、代码和验印流程一次讲清。

## 一、四个暗号：CRC-16/MODBUS 的参数

CRC 算法变种很多，同名不同参就会算出完全不同的结果。CRC-16/MODBUS 的“暗号”如下：

| 参数 | 取值 | 说明 |
| --- | --- | --- |
| 位宽 Width | 16 | 结果是一个 uint16_t |
| 多项式 Poly | 0x8005（正向）/ 0xA001（反向） | 反向写法用于低字节先算 |
| 初始值 Init | 0xFFFF | 每次新帧都从它开始 |
| 输入/输出反序 RefIn/RefOut | true / true | LSB 先入、先出 |
| 结果异或 XorOut | 0x0000 | 不再异或 |
| 标准校验值 | "123456789" → 0x4B37 | 自测用“试金石” |

记住这个测试值非常有用：代码写完先算一遍 `"123456789"`，不是 `0x4B37`，参数或位序八成写错了。

## 二、逐位算法：八次循环的慢工

最直观的实现是逐位右移：每处理一个字节，就和 CRC 异或，再循环 8 次，最低位为 1 就右移并异或 `0xA001`。

```c
#include <stdint.h>
#include <stddef.h>

uint16_t crc16_modbus(const uint8_t *data, size_t len)
{
    uint16_t crc = 0xFFFFu;
    for (size_t i = 0; i < len; ++i) {
        crc ^= (uint16_t)data[i];
        for (int b = 0; b < 8; ++b) {
            if (crc & 1u) crc = (uint16_t)((crc >> 1) ^ 0xA001u);
            else          crc = (uint16_t)(crc >> 1);
        }
    }
    return crc;
}
```

这里用 `0xA001` 而不是 `0x8005`，是因为输入和输出都按低位优先（reflected）处理。代码里每一步都显式强转回 `uint16_t`，可以避免整型提升带来的高位污染。

## 三、查表法：把八次压成一次

逐位法在常见的 Cortex-M 单片机上跑 1 KB 数据也不慢，但每字节 8 次循环仍嫌啰嗦。把 256 个字节对应的中间结果提前放进表里，就能把内层循环压成一次查表：

```c
static uint16_t crc_table[256];

void crc16_init(void)
{
    for (unsigned i = 0; i < 256; ++i) {
        uint16_t crc = (uint16_t)i;
        for (int b = 0; b < 8; ++b)
            crc = (crc & 1u) ? (uint16_t)((crc >> 1) ^ 0xA001u)
                             : (uint16_t)(crc >> 1);
        crc_table[i] = crc;
    }
}

uint16_t crc16_modbus_fast(const uint8_t *data, size_t len)
{
    uint16_t crc = 0xFFFFu;
    while (len--)
        crc = (uint16_t)((crc >> 8) ^ crc_table[(crc ^ *data++) & 0xFFu]);
    return crc;
}
```

在资源紧张的 MCU 上，建议把 512 字节的 `crc_table` 做成 `const` 放进 Flash；如果嫌麻烦，也可以上电调用一次 `crc16_init()`，开销只有 256×8 次移位。

### 收信时怎么验印

发送端先算内容，再把 CRC 按**低字节在前、高字节在后**追加到帧尾：

```c
uint16_t crc = crc16_modbus(frame, n);
frame[n]     = (uint8_t)(crc & 0xFFu);  /* 低字节 */
frame[n + 1] = (uint8_t)(crc >> 8);     /* 高字节 */
```

接收端只对前 `n` 个字节重新计算，再与末尾两字节拼出的值比较：

```c
uint16_t got  = (uint16_t)rx[n] | ((uint16_t)rx[n + 1] << 8);
uint16_t calc = crc16_modbus(rx, n);
if (got == calc) {
    /* 火漆印完整：拆信 */
}
```

一个有趣的小性质：把收到的整帧（连同末尾 CRC 两字节）一起送进 `crc16_modbus()`，结果应当为 `0x0000`。比如 Modbus 请求帧 `01 03 00 00 00 0A` 的 CRC 是 `0xCDC5`，线上低字节在前写成 `C5 CD`，整帧复算正好得 0。

## 四、三个容易盖歪的坑

- **把自己算进去**：CRC 只覆盖地址、功能码和数据，不能把末尾两个 CRC 字节也当成数据再算一遍（除非你在做上面那个“整帧结果为 0”的自检）。
- **字节序反了**：Modbus RTU 要求低字节在前。网页计算器给出 `CDC5`，串口线上应发 `C5 CD`。
- **把 CRC 当加密**：CRC 能发现大多数偶然误码，但挡不住蓄意篡改，也不能用来做身份认证；需要安全保证时请用 HMAC 或数字签名。

## 五、把火漆印盖稳

在 STM32 的串口空闲中断 + DMA 接收里，把实际收到的长度交给 `crc16_modbus()`，校验通过后再解析命令；每收到一帧新信，都要从 `0xFFFF` 重新开始算。

> 魔法不在于印章多复杂，而在于每一封信都按同一套规矩计算。

今晚合上信局的门之前，不妨用 `"123456789"` 算一次 `0x4B37`。只要这枚火漆印还是对的，你的星桥就还稳。