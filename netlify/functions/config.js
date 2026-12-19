'use strict';
// Trả về thông tin công khai để giao diện kết nối Supabase (URL và khóa anon vốn được phép công khai).
exports.handler = async () => ({
  statusCode: 200,
  headers: { 'Content-Type': 'application/json', 'Cache-Control': 'public, max-age=300' },
  body: JSON.stringify({ url: process.env.SUPABASE_URL || '', anon: process.env.SUPABASE_ANON_KEY || '' }),
});
