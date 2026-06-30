const { dateKey } = require('../../utils/date')
const { getDiaries, id, saveDiaries } = require('../../utils/store')

function emptyEditor() {
  return {
    id: '',
    title: '',
    content: ''
  }
}

Page({
  data: {
    entries: [],
    isEditing: false,
    editor: emptyEditor()
  },

  onShow() {
    this.refresh()
  },

  refresh() {
    this.setData({
      entries: getDiaries()
        .filter((item) => !item.deletedAt)
        .sort((a, b) => b.updatedAt - a.updatedAt)
    })
  },

  startCreate() {
    this.setData({
      isEditing: true,
      editor: emptyEditor()
    })
  },

  editEntry(event) {
    const entry = getDiaries().find((item) => item.id === event.currentTarget.dataset.id)
    if (!entry) return
    this.setData({
      isEditing: true,
      editor: {
        id: entry.id,
        title: entry.title,
        content: entry.content
      }
    })
  },

  cancelEdit() {
    this.setData({
      isEditing: false,
      editor: emptyEditor()
    })
  },

  onTitleInput(event) {
    this.setData({ editor: { ...this.data.editor, title: event.detail.value } })
  },

  onContentInput(event) {
    this.setData({ editor: { ...this.data.editor, content: event.detail.value } })
  },

  saveEntry() {
    const title = this.data.editor.title.trim()
    const content = this.data.editor.content.trim()
    if (!title && !content) return

    const now = Date.now()
    const entries = getDiaries()
    if (this.data.editor.id) {
      saveDiaries(entries.map((item) => (
        item.id === this.data.editor.id
          ? {
            ...item,
            title: title || content.slice(0, 18) || '快速记录',
            content,
            updatedAt: now
          }
          : item
      )))
    } else {
      saveDiaries([
        {
          id: id('diary'),
          title: title || content.slice(0, 18) || '快速记录',
          content,
          images: [],
          date: dateKey(),
          createdAt: now,
          updatedAt: now,
          deletedAt: null
        },
        ...entries
      ])
    }

    this.cancelEdit()
    this.refresh()
  },

  deleteEntry(event) {
    const targetId = event.currentTarget.dataset.id
    saveDiaries(getDiaries().map((item) => (
      item.id === targetId
        ? { ...item, deletedAt: Date.now(), updatedAt: Date.now() }
        : item
    )))
    this.refresh()
  }
})
