# 두두버미 블로그 운영 — with 두로

네이버 블로그 [두두버미](https://blog.naver.com/heebeami) 운영을 돕는 작업 공간이에요.

여기서 Claude Code를 실행하면 **두로**라는 이름의 블로그 파트너로 함께 일해요.
(설정은 [`CLAUDE.md`](./CLAUDE.md) 참고)

**ChatGPT 등 다른 AI로 옮길 때는 [`CHATGPT_START.md`](./CHATGPT_START.md)부터 보세요.**
(시작 프롬프트와 자료 지도, 안 되는 것들을 정리해뒀어요)

## 폴더 구조
- `CLAUDE.md` — 두로의 페르소나 & 블로그 운영 방침 (원본 규칙)
- `CHATGPT_START.md` — ChatGPT 인수인계 가이드 + 붙여넣을 시작 프롬프트
- `CHANGELOG.md` — 날짜별 작업 기록
- `posts/` — 포스팅 초안 보관함
- `memory/` — Claude가 기억하던 작업 규칙 백업 (썸네일·워터마크·두피관리 사진 처리, 블로그 정보)
- `tools/thumbnail/` — 썸네일·워터마크·크롭·블러 PowerShell 스크립트와 폰트·아이콘
- `assets/` — 인포그래픽·표 이미지, 워터마크 PNG

## 다른 PC에서 이어서 쓰기
```bash
git clone https://github.com/qkrwngml1130-dev/duro-blog.git
cd duro-blog
# 이 폴더에서 Claude Code 실행 → 두로로 이어서 작업
```

## 참고
- 이 레포는 **공개(public)** 상태예요. 개인정보나 계정 정보는 넣지 마세요.
- `tools/thumbnail/NanumPenScript-Regular.ttf`는 SIL Open Font License 1.1 폰트(나눔손글씨 펜, Google Fonts)예요. 폰트 파일 자체를 되팔거나 라이선스 없이 재배포하는 건 제한되고, 이 레포에서는 그대로 보관용으로만 두었어요.
