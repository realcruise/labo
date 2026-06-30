function pad(value) {
  return String(value).padStart(2, '0')
}

function dateKey(date = new Date()) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
}

function timeLabel(value = Date.now()) {
  const date = new Date(value)
  return `${pad(date.getHours())}:${pad(date.getMinutes())}`
}

function monthKey(date = new Date()) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}`
}

function friendlyDate(value) {
  const date = new Date(value)
  const today = dateKey()
  const target = dateKey(date)
  if (target === today) return `今天 ${timeLabel(value)}`
  return `${target} ${timeLabel(value)}`
}

module.exports = {
  dateKey,
  friendlyDate,
  monthKey,
  timeLabel
}
