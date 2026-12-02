function toMysqlDateTime(date) {
  return date.toISOString().replace('T', ' ').replace('Z', '000');
}

module.exports = { toMysqlDateTime };
