const { dateKey } = require('./date')

const KEYS = {
  conversations: 'labo.conversations',
  messages: 'labo.messages',
  todos: 'labo.todos',
  diaries: 'labo.diaries',
  settings: 'labo.settings'
}

const defaultSettings = {
  llmProvider: 'OpenAI',
  llmModel: 'gpt-4.1-mini',
  llmBaseURL: 'https://api.openai.com',
  llmAPIKey: '',
  llmPrompt: '',
  responseLocale: 'zh-CN',
  chatShowInputHints: true,
  personalProfile: '',
  personalLongTermGoals: ''
}

function id(prefix) {
  return `${prefix}_${Date.now()}_${Math.random().toString(16).slice(2)}`
}

function read(key, fallback) {
  const value = wx.getStorageSync(key)
  return value || fallback
}

function write(key, value) {
  wx.setStorageSync(key, value)
  return value
}

function getSettings() {
  return {
    ...defaultSettings,
    ...read(KEYS.settings, {})
  }
}

function saveSettings(settings) {
  return write(KEYS.settings, {
    ...getSettings(),
    ...settings
  })
}

function getConversations() {
  return read(KEYS.conversations, [])
}

function saveConversations(items) {
  return write(KEYS.conversations, items)
}

function getMessages() {
  return read(KEYS.messages, [])
}

function saveMessages(items) {
  return write(KEYS.messages, items)
}

function getTodos() {
  return read(KEYS.todos, [])
}

function saveTodos(items) {
  return write(KEYS.todos, items)
}

function getDiaries() {
  return read(KEYS.diaries, [])
}

function saveDiaries(items) {
  return write(KEYS.diaries, items)
}

function todayConversation() {
  const today = dateKey()
  const conversations = getConversations()
  let conversation = conversations.find((item) => item.dateKey === today)
  if (conversation) return conversation

  conversation = {
    id: id('conversation'),
    title: '今天',
    dateKey: today,
    createdAt: Date.now(),
    updatedAt: Date.now()
  }
  saveConversations([conversation, ...conversations])
  return conversation
}

function addMessage(role, content) {
  const conversation = todayConversation()
  const message = {
    id: id('message'),
    conversationId: conversation.id,
    role,
    content,
    status: 'sent',
    createdAt: Date.now(),
    updatedAt: Date.now()
  }
  const messages = [...getMessages(), message]
  saveMessages(messages)
  const conversations = getConversations().map((item) => (
    item.id === conversation.id
      ? { ...item, updatedAt: Date.now() }
      : item
  ))
  saveConversations(conversations)
  return message
}

function ensureSeedData() {
  if (!wx.getStorageSync(KEYS.settings)) {
    saveSettings(defaultSettings)
  }
  if (!wx.getStorageSync(KEYS.diaries)) {
    saveDiaries([
      {
        id: id('diary'),
        title: '开始使用 Labo',
        content: '这里会保存本地日记和每日记录。',
        date: dateKey(),
        createdAt: Date.now(),
        updatedAt: Date.now(),
        deletedAt: null
      }
    ])
  }
}

module.exports = {
  addMessage,
  getConversations,
  getDiaries,
  getMessages,
  getSettings,
  getTodos,
  id,
  saveDiaries,
  saveSettings,
  saveTodos,
  todayConversation
}
