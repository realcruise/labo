const { friendlyDate } = require('../../utils/date')
const { getMessages, getSettings } = require('../../utils/store')
const { inferTodo, sendChat } = require('../../utils/ai')
const { getTodos, id, saveTodos } = require('../../utils/store')

Page({
  data: {
    draft: '',
    isSending: false,
    messages: [],
    settings: {},
    showWelcome: true,
    lastMessageId: '',
    prompts: [
      '帮我整理今天最重要的一件事',
      '提醒我今晚复盘今天的进展',
      '记录一下今天的想法'
    ]
  },

  onShow() {
    this.refresh()
  },

  refresh() {
    const messages = getMessages().map((item) => ({
      ...item,
      time: friendlyDate(item.createdAt)
    }))
    this.setData({
      messages,
      settings: getSettings(),
      showWelcome: !messages.some((item) => item.role === 'user'),
      lastMessageId: messages.length ? messages[messages.length - 1].id : ''
    })
  },

  onInput(event) {
    this.setData({ draft: event.detail.value })
  },

  sendPrompt(event) {
    this.setData({ draft: event.currentTarget.dataset.text })
    this.sendCurrent()
  },

  sendCurrent() {
    const text = this.data.draft.trim()
    if (!text || this.data.isSending) return

    this.setData({ isSending: true, draft: '' })
    sendChat(text).then((result) => {
      if (result && result.intent === 'create_todo' && result.todoTitle) {
        this.createTodo(result.todoTitle)
      } else {
        const todoTitle = inferTodo(text)
        if (todoTitle) this.createTodo(todoTitle)
      }
      this.refresh()
    }).finally(() => {
      this.setData({ isSending: false })
    })
  },

  createTodo(title) {
    const now = Date.now()
    const todos = getTodos()
    saveTodos([
      {
        id: id('todo'),
        title,
        note: '',
        dueText: '',
        priority: 'normal',
        isCompleted: false,
        sortOrder: now,
        createdAt: now,
        updatedAt: now,
        deletedAt: null
      },
      ...todos
    ])
  },

  openHistory() {
    wx.showToast({
      title: '历史已按本地消息保存',
      icon: 'none'
    })
  },

  openSettings() {
    wx.navigateTo({ url: '/pages/settings/settings' })
  }
})
