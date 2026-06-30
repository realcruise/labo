const { getTodos, id, saveTodos } = require('../../utils/store')

Page({
  data: {
    draft: '',
    todos: []
  },

  onShow() {
    this.refresh()
  },

  refresh() {
    this.setData({
      todos: getTodos()
        .filter((item) => !item.deletedAt)
        .sort((a, b) => b.sortOrder - a.sortOrder)
    })
  },

  onInput(event) {
    this.setData({ draft: event.detail.value })
  },

  createTodo() {
    const title = this.data.draft.trim()
    if (!title) return
    const now = Date.now()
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
      ...getTodos()
    ])
    this.setData({ draft: '' })
    this.refresh()
  },

  toggleTodo(event) {
    const targetId = event.currentTarget.dataset.id
    saveTodos(getTodos().map((item) => (
      item.id === targetId
        ? { ...item, isCompleted: !item.isCompleted, updatedAt: Date.now() }
        : item
    )))
    this.refresh()
  },

  updateTitle(event) {
    this.updateTodo(event.currentTarget.dataset.id, { title: event.detail.value })
  },

  updateNote(event) {
    this.updateTodo(event.currentTarget.dataset.id, { note: event.detail.value })
  },

  updateTodo(targetId, patch) {
    saveTodos(getTodos().map((item) => (
      item.id === targetId
        ? { ...item, ...patch, updatedAt: Date.now() }
        : item
    )))
    this.refresh()
  },

  deleteTodo(event) {
    const targetId = event.currentTarget.dataset.id
    saveTodos(getTodos().map((item) => (
      item.id === targetId
        ? { ...item, deletedAt: Date.now(), updatedAt: Date.now() }
        : item
    )))
    this.refresh()
  }
})
