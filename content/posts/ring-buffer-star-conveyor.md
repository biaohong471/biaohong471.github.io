---
title: "星痕传送带：嵌入式环形缓冲区（Ring Buffer）手记"
date: 2026-12-23
draft: false
summary: "流星信笺像串口数据一样不停落下，魔法工坊靠一条首尾相接的星痕传送带接住了它们——看懂并手写一个可直接上板的 C 语言环形缓冲区。"
description: "从星夜工坊的比喻讲清嵌入式环形缓冲区的原理、判空与判满、单生产者单消费者无锁写法，附可直接编译的 C 代码与选型对照表。"
tags: ["嵌入式", "C语言", "环形缓冲区", "串口", "魔法手记"]
categories: ["魔法手记"]
cover:
    image: "images/cover-ring-buffer.jpg"
    alt: "星空云海上的魔法工坊里，一只披着星星斗篷的小狐狸提着暖黄灯笼，把流星信笺放上首尾相连的金色星尘传送带"
    caption: "把落下的流星，轻轻放上传送带"
    responsiveImages: false
ShowToc: true
TocOpen: false
ShowReadingTime: true
ShowWordCount: true
---

云海之上的星夜工坊，每晚都会收到一场流星雨。

不过这些流星落下时，都已经被夜空折成了一封封巴掌大的信笺，带着一点未熄灭的星火，噼里啪啦地掉进工坊的天窗。守夜的小狐狸阿澈负责把它们收好、拆开、按日期归档。

刚开始，阿澈用的是最笨的办法：每落下一封信，他就把手里的活停掉，跑去把信抱进仓库，再回来继续。可流星雨不会等他——他刚转身，天窗下面就又堆了一小摞。

> 在嵌入式世界里，串口、ADC、DMA 就是那场不会等人的流星雨；主循环，就是那个忙不过来的小狐狸。

后来老匠人给了他一条神奇的东西：一条首尾相接、永远在缓慢转动的**星痕传送带**。流星信笺从固定的一头放上去，另一头按先后顺序取走；传送带转满一圈就从头再来。从此，收信和归档可以同时进行，谁也不耽误谁。

这条传送带，在单片机里就叫**环形缓冲区（Ring Buffer）**。

## 一、为什么是「环形」：两个计数就够了

环形缓冲区的本质是一块普通数组，加上两个一路递增的计数：

- **写计数 `w`**（生产者维护）：下一个字节写到哪；
- **读计数 `r`**（消费者维护）：下一个要读的字节在哪。

真正访问数组时，用 `w & (size - 1)` 取下标——只要容量 `size` 是 **2 的幂**，按位与就等价于取余，比 `%` 快得多，也不会在中断里引入除法开销。

它天生满足 FIFO（先进先出），最适合「一头狂写、一头慢慢读」的场景：

- 串口中断收字节 → 主循环解析协议；
- ADC 采样中断存数据 → 主循环打包上传；
- DMA 搬运数据 → CPU 处理后释放。

## 二、判空和判满，别再写错

最经典的坑是「满」和「空」都写成 `w == r`。常见的两种解法：

| 方案 | 判满条件 | 实际可用容量 | 特点 |
| --- | --- | --- | --- |
| 留一格法 | `(w + 1) & (size - 1) == r` | `size - 1` | 省一个计数变量，但容量少一格 |
| 差值计数法（本文） | `(uint32_t)(w - r) >= size` | `size` | 逻辑直观、容量满额，多占一个计数变量 |

本文用差值计数法：无符号减法 `w - r` 天然得到「在途字节数」，空就是 `0`，满就是 `size`。`uint32_t` 要连续写入四十多亿字节才会回绕，而回绕之后差值依然正确。

另外三个嵌入式里常踩的坑：

1. **共享计数要加 `volatile`**：`w` 和 `r` 会被中断和主循环分别修改，编译器不能把它们缓存进寄存器。
2. **先写数据，再发布计数**：生产者必须把字节放进数组之后，最后一步才更新 `w`；消费者先读 `w` 判断非空，再读数组——顺序反了就会读到「半成品」。如果编译器优化很激进，可以在写数据与更新 `w` 之间加一句 `__asm volatile("" ::: "memory");` 作为编译屏障。
3. **单生产者单消费者才无锁**：下面代码默认「一个中断写、一个主循环读」，并运行在 32 位 Cortex-M 这类对齐 32 位访问可原子完成的核上；如果是多生产者、多消费者，或者 8 位单片机（读写 32 位计数并非原子），就老老实实关中断或加锁。

## 三、可直接落地的 C 代码

保存为 `ringbuf.h`，不依赖任何 HAL 库，放进 STM32 / GD32 工程就能用：

```c
#ifndef RINGBUF_H
#define RINGBUF_H

#include <stdint.h>

typedef struct {
    uint8_t *buf;
    uint32_t size;        /* 必须是 2 的幂 */
    volatile uint32_t w;  /* 写计数，仅生产者修改 */
    volatile uint32_t r;  /* 读计数，仅消费者修改 */
} ringbuf_t;

static inline void ringbuf_init(ringbuf_t *rb, uint8_t *storage, uint32_t size)
{
    rb->buf = storage;
    rb->size = size;
    rb->w = 0;
    rb->r = 0;
}

static inline uint32_t ringbuf_used(const ringbuf_t *rb)
{
    return (uint32_t)(rb->w - rb->r);
}

static inline uint32_t ringbuf_free(const ringbuf_t *rb)
{
    return rb->size - ringbuf_used(rb);
}

/* 生产者（例如串口中断）：写入 1 字节，缓冲区满时返回 0 */
static inline int ringbuf_put(ringbuf_t *rb, uint8_t byte)
{
    uint32_t w = rb->w;
    if ((uint32_t)(w - rb->r) >= rb->size) {
        return 0;                               /* 满 */
    }
    rb->buf[w & (rb->size - 1)] = byte;
    rb->w = w + 1;                              /* 写完数据，最后发布写计数 */
    return 1;
}

/* 消费者（例如主循环）：取出 1 字节，缓冲区空时返回 0 */
static inline int ringbuf_get(ringbuf_t *rb, uint8_t *out)
{
    uint32_t r = rb->r;
    if (rb->w == r) {
        return 0;                               /* 空 */
    }
    *out = rb->buf[r & (rb->size - 1)];
    rb->r = r + 1;                              /* 读完数据，最后发布读计数 */
    return 1;
}

#endif /* RINGBUF_H */
```

接进串口中断与主循环的典型用法（寄存器名以 STM32F1 系列为例，其他系列替换成对应的 CMSIS 名称即可）：

```c
#include "ringbuf.h"

#define RB_SIZE 64
static uint8_t rb_mem[RB_SIZE];
static ringbuf_t uart_rb;

/* 串口 1 接收中断：只负责把字节放上传送带 */
void USART1_IRQHandler(void)
{
    if (USART1->SR & USART_SR_RXNE) {
        uint8_t ch = (uint8_t)(USART1->DR & 0xFF);
        ringbuf_put(&uart_rb, ch);   /* 满了就丢弃，绝不在中断里等待 */
    }
}

int main(void)
{
    uint8_t ch;

    ringbuf_init(&uart_rb, rb_mem, RB_SIZE);
    /* uart_init(); 并开启 RXNE 中断 */
    for (;;) {
        while (ringbuf_get(&uart_rb, &ch)) {
            /* 主循环按自己的节奏处理，例如组包、解析协议 */
        }
        /* 处理其他任务，或进入低功耗睡眠 */
    }
}
```

想先在电脑上验证逻辑，可以再配一个几行的测试程序：`gcc test_rb.c -o test_rb` 编译运行即可。

```c
/* test_rb.c */
#include <stdio.h>
#include "ringbuf.h"

int main(void)
{
    uint8_t mem[8];
    ringbuf_t rb;
    uint8_t v;

    ringbuf_init(&rb, mem, sizeof mem);
    for (int i = 0; i < 10; i++) {
        printf("put %d -> %d\n", i, ringbuf_put(&rb, (uint8_t)i));
    }
    printf("used=%u free=%u\n", ringbuf_used(&rb), ringbuf_free(&rb));
    while (ringbuf_get(&rb, &v)) {
        printf("%u ", v);
    }
    printf("\nused=%u\n", ringbuf_used(&rb));
    return 0;
}
```

运行后前 8 次写入成功、后 2 次返回 0，读出顺序为 `0 1 2 3 4 5 6 7`，最后 `used=0`。

## 四、为什么中断里只做「放上去」

阿澈后来明白，传送带真正的功劳不是「更快」，而是**把两件事解耦**：天窗接信只负责放到传送带上，转身就走；整理和归档按自己的节奏慢慢来。

对应到代码里：

- 中断服务函数只做搬运，不解析、不等待、不调用阻塞函数；
- 缓冲区满时直接返回失败（丢弃或由上层重发），而不是在中断里死等；
- 主循环用 `while (ringbuf_get(&uart_rb, &ch))` 把积压的字节一次处理干净，再去看别的任务。

> 单片机的实时性，很多时候不是算得快，而是从不该等的地方离开。

夜深了，阿澈把灯挂在传送带旁，自己去泡了一杯热茶。流星还在落，传送带不紧不慢地转着——只要规则提前想清楚，魔法和代码，其实是一回事。