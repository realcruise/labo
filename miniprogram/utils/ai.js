const { addMessage, getSettings } = require('./store')

function inferTodo(text) {
  const source = text.trim()
  if (!source) return null
  const markers = ['提醒我', '待办', '加入待办', '记得', '帮我记']
  const matched = markers.some((marker) => source.includes(marker))
  if (!matched) return null
  return source
    .replace(/^(请|帮我)?(提醒我|把|将|帮我记得|记得|加入待办|待办)[:：\s]*/u, '')
    .trim() || source
}

function mockReply(text) {
  const todoTitle = inferTodo(text)
  if (todoTitle) {
    return {
      intent: 'create_todo',
      reply: `已识别为待办：${todoTitle}`,
      todoTitle
    }
  }

  if (/日记|记录|今天/.test(text)) {
    return {
      intent: 'chat',
      reply: '我会先把这段作为对话记录留在本地。需要沉淀成日记时，可以到“日记”页新建。'
    }
  }

  return {
    intent: 'chat',
    reply: '我已收到。小程序版本当前优先保证本地记录闭环；配置模型后可以在这里接入 OpenAI 兼容接口。'
  }
}

function requestChatCompletion(text) {
  const settings = getSettings()
  const apiKey = settings.llmAPIKey.trim()
  const model = settings.llmModel.trim()
  const baseURL = settings.llmBaseURL.trim().replace(/\/$/, '')
  const chatURL = baseURL.endsWith('/v1')
    ? `${baseURL}/chat/completions`
    : `${baseURL}/v1/chat/completions`

  if (!apiKey || !model || !baseURL) {
    return Promise.resolve(mockReply(text))
  }

  return new Promise((resolve) => {
    wx.request({
      url: chatURL,
      method: 'POST',
      header: {
        Authorization: `Bearer ${apiKey}`,
        'Content-Type': 'application/json'
      },
      data: {
        model,
        messages: [
          {
            role: 'system',
            content: settings.llmPrompt || '你是 Labo，一个本地优先的生活助理。用简洁中文回复。'
          },
          {
            role: 'user',
            content: text
          }
        ],
        temperature: 0.4
      },
      success(res) {
        const content = res.data && res.data.choices && res.data.choices[0] && res.data.choices[0].message
          ? res.data.choices[0].message.content
          : ''
        resolve({
          intent: 'chat',
          reply: content || mockReply(text).reply
        })
      },
      fail() {
        resolve(mockReply(text))
      }
    })
  })
}

function sendChat(text) {
  const content = text.trim()
  if (!content) return Promise.resolve(null)

  addMessage('user', content)
  return requestChatCompletion(content).then((result) => {
    addMessage('assistant', result.reply)
    return result
  })
}

module.exports = {
  inferTodo,
  sendChat
}
