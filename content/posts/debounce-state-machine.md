---
title: "星门按钮的安定咒：非阻塞按键消抖状态机手记"
date: 2026-12-29
draft: false
summary: "星门黄铜按钮一按就抖出一串假信号，用 5 ms 采样、连续 4 次一致才翻转的非阻塞状态机，让按钮只听一次话。"
description: "一篇讲清机械按键硬件抖动与软件消抖的嵌入式手记，给出可直接移植的 C 语言状态机实现、时序验证与常见坑。"
tags: ["嵌入式", "C语言", "按键消抖", "状态机", "GPIO", "魔法手记"]
categories: ["魔法手记"]
cover:
    image: "images/cover-debounce-state-machine.jpg"
    alt: "星门前的黄铜按钮旁，戴护目镜围红围巾的小猫头鹰抬起翅膀按下按钮，按钮周围浮着几圈金色光晕与重影，远处是星空、满月、流星与发光水母"
    caption: "星门按钮的安定咒：连续四次都一样，才承认你按下了"
    responsiveImages: false
ShowToc: true
TocOpen: false
ShowReadingTime: true
ShowWordCount: true
---

云海尽头的星门前，值夜的小猫头鹰阿矩最近很发愁。那枚黄铜圆按钮明明只按了一下，门上的星灯却闪了四五回，有时还会自己亮起来。奶奶留下的《星门值守手记》里只写了一行字：“按钮犯抖时，别急着信它。”

阿矩把听诊器贴到按钮上，听见里面“咔哒、咔哒”抖个不停。原来这不是魔法故障，而是每个机械按键都会经历的小脾气——**接触抖动**。

## 一、抖动从哪里来

机械按键靠金属弹片接触导通。按下去的几毫秒里，弹片会先弹开、再碰上、再弹开，最后才稳稳贴合。反映到 GPIO 上，就是电平在 0 和 1 之间快速跳出一串毛刺，通常持续 5～20 ms；按键老化、引线太长或环境潮湿时还会更久。

如果单片机每 1 ms 就读一次引脚，这一小段抖动就可能被当成好几次“按下”：灯闪多下、菜单跳两格，甚至让继电器频繁吸合。对靠中断或低功耗唤醒的系统来说，一个抖动的按键还可能触发一堆无用中断。

> 按键按下的不是一次干净的边沿，而是一小段灌进数字世界的噪声。

## 二、为什么不要 `delay_ms(20)`

| 做法 | 思路 | 存在的问题 |
| --- | --- | --- |
| 检测到按下后 `delay_ms(20)` | 阻塞等抖动过去 | 主循环被卡住，通信、采样、看门狗照顾不到 |
| 定时 10 ms 读两次相同 | 连续确认 | 窗口偏短，较长抖动仍可能误判 |
| 状态机连续计数 | 每个节拍只做比较和累加 | 非阻塞，消抖时长可调，推荐 |

`delay_ms(20)` 看似简单，却会让整个系统停下来陪一个按钮发呆。嵌入式里更稳的做法，是把“等它安静”拆成很多个几毫秒的小检查，交给**非阻塞状态机**完成。

## 三、状态机怎么想

把按键的两个稳定状态记成“松开”和“按下”，再给每个按键配一个小计数器，规则只有四条：

- 每 5 ms 采样一次引脚，把低电平有效换算成 `true` 表示按下；
- 新采样与当前稳定状态不同，计数器加一；相同就清零；
- 只有连续 4 次（4 × 5 ms = 20 ms）都不同，才承认稳定状态翻转；
- 只在“松开 → 按下”翻转时返回一次 `true`，长按不会连续触发。

中途只要有一次回弹到旧电平，计数器立刻归零，之前抖出的“假动作”全部作废。就像星门卫兵反复问四次“你真的要进去吗”，四次回答一致才肯开门。

### 状态转移表

| 当前稳定状态 | 本次采样 | 计数器动作 | 结果 |
| --- | --- | --- | --- |
| 松开 | 松开 | 清零 | 保持松开 |
| 松开 | 按下 | 加一 | 连续 4 次才切到按下，并触发一次 |
| 按下 | 按下 | 清零 | 保持按下，不重复触发 |
| 按下 | 松开 | 加一 | 连续 4 次才切回松开 |

## 四、可直接搬上板的 C 代码

下面是完整的按键消抖模块，采样与计数部分不依赖任何芯片库，移植时只改引脚读取函数即可。

```c
/* button.h */
#ifndef BUTTON_H
#define BUTTON_H

#include <stdbool.h>
#include <stdint.h>

#define BTN_TICK_MS       5U   /* 采样周期：5 ms */
#define BTN_STABLE_TICKS  4U   /* 连续 4 次一致：20 ms 消抖窗口 */

typedef struct {
    bool    stable;     /* 当前稳定状态：true = 按下 */
    uint8_t diff_cnt;   /* 与稳定状态连续不同的采样次数 */
} Button;

void Button_Init(Button *b, bool pressed_now);
bool Button_Tick(Button *b, bool pressed_now);

#endif
```

```c
/* button.c */
#include "button.h"

void Button_Init(Button *b, bool pressed_now)
{
    b->stable = pressed_now;   /* 上电时按实际电平初始化，避免误触发 */
    b->diff_cnt = 0U;
}

/* 每 BTN_TICK_MS 调用一次；稳定按下时返回 true 一次 */
bool Button_Tick(Button *b, bool pressed_now)
{
    if (pressed_now != b->stable) {
        if (++b->diff_cnt >= BTN_STABLE_TICKS) {
            b->stable = pressed_now;
            b->diff_cnt = 0U;
            return b->stable;  /* 松开返回 false，按下返回 true */
        }
    } else {
        b->diff_cnt = 0U;      /* 回到旧电平，之前的抖动作废 */
    }
    return false;
}
```

在 STM32 上，按键一端接 PA0、另一端接 GND，引脚配置为内部上拉输入，按下即为低电平：

```c
/* 读取函数与主循环片段，以 STM32F1 HAL 为例 */
static inline bool button_read_pressed(void)
{
    return HAL_GPIO_ReadPin(GPIOA, GPIO_PIN_0) == GPIO_PIN_RESET;
}

Button key;
Button_Init(&key, button_read_pressed());

/* 定时器每 5 ms 将 volatile bool g_tick_5ms 置 true */
if (g_tick_5ms) {
    g_tick_5ms = false;
    if (Button_Tick(&key, button_read_pressed())) {
        StarGate_Toggle();   /* 一次稳定按下，只执行一次动作 */
    }
}
```

## 五、实测与常见坑

把采样函数单独拿出来在电脑上跑模拟：前 5 次采样为 `按下、松开、按下、按下、按下`，其中第 2 次是回弹，计数器走到 1 后被清零；接着第 3～6 次连续为按下，第 6 次累计满 4，稳定状态才翻转并输出一次触发。按住期间继续采样只会清零计数，松开同样要连续 4 次才更新状态。

几个容易忽略的细节：

- **每个按键一个结构体**，不能共用计数器，否则两个键会互相清零；
- **采样周期必须固定**，推荐放 5 ms 定时节拍或时间片里调度，别在 `while(1)` 里裸轮询；
- **上电先同步真实电平**，如果开机时按键正好被按住或卡住，`Button_Init` 能避免立刻误报一次；
- **硬件滤波也别省**：按键两端并联 100 nF 电容、串联几百欧电阻，能先滤掉一部分毛刺，软件消抖负责剩下的；
- **消抖窗口按器件调**：普通轻触按键 10～20 ms 足够，工业面板或长线按键可放宽到 30～50 ms，但别太长，否则手感发迟钝。

> 消抖不是把按钮变慢，而是让系统在听清第一声之后再回答。

阿矩把这段代码刻进星门值守灯里。现在黄铜按钮再抖，星门也只回应一次；它终于明白奶奶那句话的后半句——**“等它安静下来，再相信它。”**