const { friendlyDate } = require('../../utils/date')
const { getDiaries, getMessages, getTodos } = require('../../utils/store')

Page({
  data: {
    messageCount: 0,
    openTodoCount: 0,
    doneTodoCount: 0,
    diaryCount: 0,
    recent: []
  },

  onShow() {
    const messages = getMessages()
    const todos = getTodos().filter((item) => !item.deletedAt)
    const diaries = getDiaries().filter((item) => !item.deletedAt)
    const recent = [
      ...messages.map((item) => ({
        id: item.id,
        label: item.role === 'user' ? item.content : 'AI 回复',
        date: friendlyDate(item.createdAt),
        at: item.createdAt
      })),
      ...diaries.map((item) => ({
        id: item.id,
        label: item.title,
        date: item.date,
        at: item.updatedAt
      }))
    ].sort((a, b) => b.at - a.at).slice(0, 6)

    this.setData({
      messageCount: messages.length,
      openTodoCount: todos.filter((item) => !item.isCompleted).length,
      doneTodoCount: todos.filter((item) => item.isCompleted).length,
      diaryCount: diaries.length,
      recent
    })
  }
})
