# Labo 微信小程序

这是 Labo 的原生微信小程序版本，和现有 SwiftUI iOS 工程并存。

## 打开方式

1. 打开微信开发者工具。
2. 导入项目目录 `miniprogram/`。
3. AppID 可先使用测试号；真实发布前替换 `project.config.json` 里的 `appid`。

## 已实现

- 对话页：本地消息保存、欢迎提示、OpenAI 兼容 `/v1/chat/completions` 调用、无配置时本地模拟回复。
- 待办页：本地新增、编辑、完成、软删除。
- 日记页：本地新增、编辑、删除。
- 统计页：聚合本地消息、待办、日记数量和最近记录。
- 设置页：保存模型、Base URL、API Key、Prompt 和个人资料。

## 存储边界

当前版本使用微信本地 storage，key 前缀为 `labo.`。没有接入远程业务数据库，也没有账号体系。

## 说明

小程序环境无法直接复用 SwiftData、SwiftUI、iOS PhotosPicker、iFlytek 原生录音链路和本地文件存储实现，所以这里采用原生小程序页面与 JS service 层重建主要功能闭环。
