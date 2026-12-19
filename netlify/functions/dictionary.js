'use strict';
const { route, handlers } = require('../lib/ai');
exports.handler = route(handlers.dictionary);
