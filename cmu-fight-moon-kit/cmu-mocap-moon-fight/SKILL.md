---
name: cmu-mocap-moon-fight
description: CMU 무료 모캡(BVH)으로 로블록스 R15 격투 동작을 만들어 Moon Animator 2 파일로 넣을 때 사용. '격투 동작 넣어줘', 'CMU', '문애니메이터 액션', '몸 안 쓰고 액션 만들기' 요청.
---

# CMU 격투 모캡 → R15 → Moon Animator 2 파일

사용자와는 한국어로 짧게 대화한다. 사용자에게 몸 연기나 직접 촬영을 제안하지 않는다. 저장(Ctrl+S)은 사용자가 한다.
이 폴더의 파일: `pick.py`(구간 고르기), `bvh2json.py`(변환), `run.py`(목록 일괄 변환), `mk.py`(rbxmx 만들기), `viz.py`(막대인형 확인), `KStoMoon.luau`(스튜디오 모듈).

## 왜 이 방법인가
- CMU 모캡(GitHub `adventuring/mocap`, BVH)은 연구·상업 무료이고 실제 사람 동작이라 팔꿈치·무릎이 살아 있다.
- Moon 무료 R6 팩을 R15로 바꾸면 팔다리가 펴진 채라 어색했다. Higgsfield 라이브러리는 유료 크레딧, Roblox `generate_animation`은 두 사람 접촉 동작이 약하다 → 맞기·쓰러지기 보조용.

## 순서
1. **비트 확인**: 콘티의 동작 이름을 사용자 말 그대로 목록으로 보여 주고 확인받는다. 이름을 짐작해서 붙이지 않는다.
2. **필요한 파일만 받기**
   ```
   git clone --filter=blob:none --no-checkout https://github.com/adventuring/mocap cmu
   cd cmu && git ls-tree -r --name-only HEAD | grep -E "/(13_17|135_04)\."
   git sparse-checkout init --no-cone
   git sparse-checkout set --no-cone "/CMU/13.various-everyday-behaviors/13_17*" ...
   git checkout master
   ```
   자주 쓰는 클립: 복싱 13_17/13_18/14_01, 앞차기 135_04·144_05, 돌려차기 135_07, 옆차기 135_11, 지르기 135_09, 펀치콤보 144_20/144_13, 막기 144_07/144_26, 펀치킥 141_14, 칼싸움 02_07, 옆돌기 49_06/144_01, 구르기 111_21, 비틀거리기 104_13.
3. **구간 고르기 + 막대인형 시트**: `python3 pick.py`(cmu 폴더에서) → 손발 속도 합이 가장 큰 4.5초. 0프레임은 T포즈라 0.1초부터. `run.py`의 목록(L)에 구간을 적고 실행 → `json/`. `python3 viz.py 이름1 이름2 …`로 8컷 시트 1장을 먼저 본다. 이상하면 변환하지 않는다.
4. **rbxmx 만들기**: `python3 mk.py` → `MocapAnims_CMU.rbxmx`(30fps KeyframeSequence 모음). 사용자에게 스튜디오 3D 화면에 끌어다 놓아 달라고 한다(유일한 수동 단계). 도착하면 ReplicatedStorage로 옮긴다.
5. **Moon 파일**: 대상 리그가 Motor6D 15개인지 먼저 센다(AnimationConstraint 리그면 Motor6D 대역을 만든다). `KStoMoon.luau`를 ModuleScript로 넣고 클립마다 `K.convert(ks, rig, ks.Name)` + `task.wait()`.
6. **점검**: 숫자로 확인(모든 파트 최저 꼭짓점 = 바닥 0.00). 그림이 필요하면 복제 리그 파트를 모두 Anchored로 두고 FK로 CFrame을 직접 넣은 뒤 캡처 1장(편집 모드에서 C1만 바꾸면 파트가 안 움직인다). 끝나면 미리보기 삭제, `Selection:Set({})`(리그가 선택돼 있으면 Moon 파일 목록이 비어 보인다).
7. **보고**: 동작 목록, 확인한 것/미확인, Ctrl+S 요청. 맞기·쓰러지기는 CMU에 거의 없으니 다른 재료로 채우자고 제안.

## 변환 공식 (bvh2json.py)
- CMU BVH 뼈대: hip, abdomen, chest, neck, head, r/lCollar, Shldr, ForeArm, Hand, Buttock, Thigh, Shin, Foot. 루트 채널 ZYX, 관절 ZXY. 채널 0 = T포즈, Y 위, 얼굴 +Z.
- 로컬 회전 = 채널 순서대로 곱, 전역 G = G_parent·R. 로블록스 월드 W = M·G·Mᵀ (M = diag(-1,1,-1)).
- 팔다리 = W·A (A = 아래(0,-1,0)를 M·자식OFFSET 방향으로 돌리는 최단 회전). 몸통·머리·발은 A = I.
- 구간 시작의 엉덩이 방향을 정면으로 맞추고, 수평 이동은 구간 시작 0, 이동량 ÷ 다리 길이.
- Moon 키 값 = default·T⁻¹ (Part1 = Part0·C0·T·default⁻¹), 60fps.

## 규칙
- 조명·속성 등을 바꾸기 전에 원래 값을 저장하고 끝에 복원한다.
- 큰 스크립트는 통째로 읽지 않고 `string.find`로 필요한 부분만.
- 바닥 맞춤 때문에 점프 체공은 사라진다. 무술 걷기(135_*)는 구간 중 몸을 돌리거나 이동할 수 있다.
