const { getSettings, saveSettings } = require('../../utils/store')

Page({
  data: {
    settings: {}
  },

  onLoad() {
    this.setData({ settings: getSettings() })
  },

  onFieldInput(event) {
    const key = event.currentTarget.dataset.key
    this.setData({
      settings: {
        ...this.data.settings,
        [key]: event.detail.value
      }
    })
  },

  onSwitchChange(event) {
    this.setData({
      settings: {
        ...this.data.settings,
        chatShowInputHints: event.detail.value
      }
    })
  },

  save() {
    saveSettings(this.data.settings)
    wx.showToast({
      title: '已保存',
      icon: 'success'
    })
  }
})
