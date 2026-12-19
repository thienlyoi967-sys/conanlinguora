# LINGUORA TRANSLATE – Netlify + Supabase + Gemini

- **Netlify**: chạy giao diện (thư mục `public`) và 4 function trong `netlify/functions` (config, translate, image, dictionary).
- **Supabase**: đăng ký/đăng nhập (email, Google, Apple), quên mật khẩu, lưu hồ sơ và lịch sử. Bảo mật bằng Row Level Security.
- **Gemini**: dịch văn bản, ảnh và tra từ điển, gọi từ Netlify Function nên khóa không lộ ra trình duyệt.

Không cần `npm install` hay build. Netlify chỉ cần đưa thư mục lên.

## Các bước
1. **Supabase → SQL Editor**: dán toàn bộ `supabase/schema.sql` rồi Run.
2. **Supabase → Authentication**:
   - *URL Configuration*: đặt **Site URL** là địa chỉ Netlify của bạn, và thêm cùng địa chỉ đó vào **Redirect URLs** (thêm cả `http://localhost:8888` nếu chạy thử bằng `netlify dev`).
   - *Sign In / Providers*: bật **Email**, và **Google** / **Apple** nếu muốn (điền Client ID/Secret theo hướng dẫn của Supabase, Callback URL do Supabase cung cấp).
   - Nên đặt độ dài mật khẩu tối thiểu là 8.
   - Email xác nhận/quên mật khẩu: gói miễn phí gửi được ít email, hãy cấu hình SMTP riêng nếu dùng thật.
3. **GitHub**: đưa toàn bộ thư mục này lên repo.
4. **Netlify → Add new site → Import from Git** chọn repo. Build command để trống, Publish directory `public` (đã có trong `netlify.toml`).
5. **Netlify → Site configuration → Environment variables**:
   - `SUPABASE_URL` (Project URL)
   - `SUPABASE_ANON_KEY` (anon public key)
   - `GEMINI_API_KEY`
   - `GEMINI_MODEL` (tùy chọn, mặc định `gemini-2.5-flash`)
   Sau khi thêm biến, bấm **Deploy** lại.

Không dùng `service_role` key ở bất kỳ đâu trong dự án này.

## Lưu ý
- Dịch và tra từ **yêu cầu đăng nhập** (để chống lạm dụng khóa Gemini). Mỗi người tối đa 20 lượt mỗi phút.
- Netlify Function gói miễn phí chạy tối đa khoảng 10 giây. Ảnh quá phức tạp hoặc văn bản rất dài có thể báo hết thời gian, khi đó hãy chia nhỏ.
- Đăng nhập bằng **email** (không còn đăng nhập bằng tên).
- Đổi email trong hồ sơ sẽ gửi thư xác nhận tới địa chỉ mới.
- Chưa có nút Microsoft, thông báo đẩy, và PDF dạng ảnh quét (dùng "Dịch hình ảnh").
