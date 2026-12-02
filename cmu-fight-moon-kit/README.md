# 🥋 몸 안 쓰고 격투 동작 만드는 키트 (DAY 4)

액션 쇼츠를 만들고 싶은데 **직접 몸으로 찍기는 싫다면?**
카네기멜런 대학의 실제 사람 모캡(CMU, 연구·상업 무료)을 로블록스 R15 동작으로 바꾸고,
**Moon Animator 2 파일**로 바로 넣어 주는 스킬과 프롬프트예요. 팔꿈치·무릎이 살아 있는 진짜 동작이 들어갑니다.

## 📥 다운로드
👉 **[키트 한 번에 받기 (zip)](https://github.com/tatakuResourceCenter/tataku-shorts-factory/raw/main/cmu-fight-moon-kit/격투모션_키트.zip)**

## ⚡ 방법 1 — 붙여넣기 (Claude Code / 스튜디오 MCP 연결 필요)
[`PASTE_PROMPT_격투모션.txt`](PASTE_PROMPT_격투모션.txt) 내용을 새 채팅 첫 메시지로 붙여넣고, `[필요한 동작 목록]`만 바꾸세요.

## 🧩 방법 2 — 스킬 설치 (매번 자동 적용)
[`cmu-mocap-moon-fight.zip`](https://github.com/tatakuResourceCenter/tataku-shorts-factory/raw/main/cmu-fight-moon-kit/cmu-mocap-moon-fight.zip) 을 Claude **설정 → 기능(Capabilities) → 스킬 → 업로드** (Claude Code는 `~/.claude/skills/` 에 폴더째 복사)

## 🔁 흐름
| 단계 | 하는 일 | 누가 |
|---|---|---|
| 1 | 콘티의 동작 이름 확정 | 나 |
| 2 | CMU에서 필요한 BVH만 받기 (전체 1.8GB 중 필요한 것만) | 클로드 |
| 3 | 동작이 가장 많은 4.5초 자동 선택 → 막대인형 시트로 확인 | 클로드 |
| 4 | R15 변환 → `MocapAnims_CMU.rbxmx` | 클로드 |
| 5 | rbxmx를 스튜디오 화면에 **끌어다 놓기** | 나 (유일한 수동 단계) |
| 6 | Moon 파일 만들기 + 바닥 맞춤 | 클로드 |
| 7 | Moon에서 재생해 확인 | 나 |

## 📦 들어 있는 것
| 파일 | 역할 |
|---|---|
| `cmu-mocap-moon-fight/SKILL.md` | 스킬 본문 (순서·공식·주의) |
| `pick.py` | 손발 속도로 4.5초 구간 고르기 |
| `bvh2json.py` | BVH → R15 월드 회전 변환 |
| `run.py` | 클립 목록 일괄 변환 |
| `viz.py` | 막대인형 8컷 시트 |
| `mk.py` | KeyframeSequence rbxmx 만들기 |
| `KStoMoon.luau` | 스튜디오 모듈: KS → Moon Animator 2 파일 + 바닥 맞춤 |

## 🥊 자주 쓰는 CMU 클립
복싱 13_17·13_18·14_01 / 앞차기 135_04·144_05 / 돌려차기 135_07 / 옆차기 135_11 / 지르기 135_09 / 펀치콤보 144_20·144_13 / 막기 144_07·144_26 / 펀치킥 141_14 / 칼싸움 02_07 / 옆돌기 49_06·144_01 / 구르기 111_21 / 비틀거리기 104_13

## ⚠️ 알아 둘 것
- 바닥 맞춤 때문에 점프 체공은 사라져요.
- 맞고 날아가기·쓰러지기는 CMU에 거의 없어요 → 다른 재료로 채우기.
- 대상 리그는 Motor6D R15여야 해요 (Moon은 Motor6D만 움직임).

만든 사람: 타타꾸패밀리 · YouTube @tata-ku
