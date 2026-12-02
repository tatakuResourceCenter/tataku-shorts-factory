---
name: roblox-blender-cam-face
description: 로블록스 드라마·쇼츠를 만들 때 사용. 캐릭터 동작을 블렌더(RBXMonkey)에서 다듬어 다시 가져오고, 걸음에 맞춰 흔들리는 카메라와 머리 곡면에 붙는 얼굴을 넣는다. 작업이 끝나면 반성시간으로 규칙을 남긴다.
---

# 로블록스 ↔ 블렌더 동작 · 걸음 카메라 · 곡면 얼굴

사용자와는 한국어로 짧게 대화한다. 확인하지 않은 것은 "미확인"이라고 쓴다. 저장(Ctrl+S)은 사용자가 한다.
같은 폴더의 `code/`에 실제로 쓰던 코드 4개가 있다. 캐릭터 이름(`YJM_0613`)만 사용자의 캐릭터 이름으로 바꿔서 쓴다.

## 1. 로블록스 → 블렌더 → 로블록스 (동작만 왕복)
**왜:** 기본 애니메이션은 딱딱하다. 블렌더에서 뼈를 곡선으로 다듬으면 달리기·격투가 자연스러워진다.

준비(한 번만):
1. 블렌더 애드온 **RBXMonkey**(Roblox Animations Importer/Exporter)를 설치한다. Edit > Preferences > Add-ons > Install from Disk.
2. 스튜디오 플러그인 **"RBXMonkey – Blender Animations"**를 Creator Store에서 설치한다.
3. 블렌더 Preferences > System > Allow Online Access를 켜고 RBXMonkey 탭에서 Login.
   - 로그인 콜백이 31337 포트를 쓴다. 같은 포트를 쓰는 서버가 있으면 잠깐 끄고 로그인한다.

보내기:
1. 스튜디오에서 캐릭터 모델 우클릭 > 파일에 저장(.rbxm).
2. 블렌더 RBXMonkey로 .rbxm을 가져온다(`__<이름>_Armature`가 생긴다).

다듬기:
- 키는 베지어(AUTO_CLAMPED). 직선 보간은 로봇처럼 보인다.
- 머리·아래팔·손은 몸통보다 **2프레임 늦게** 따라오게(오버랩).
- 펀치는 허리를 +30° 비튼다. 달리기 예: 30fps 20프레임, 앞으로 11°, 다리 ±42°, 무릎 최대 100°, 팔 ±50°, 바운스 0.16.
- 캐릭터는 블렌더 +Y를 본다. 팔 레스트가 A포즈이니 팔 회전은 "레스트 → 수직 아래"로 보정한 뒤 곱한다.

가져오기:
1. 블렌더에서 Bake → 클립보드에 데이터가 생긴다.
2. 스튜디오 플러그인 "Import Animation from Clipboard" → 붙여넣기 → **Save Animation to Rig**.
3. 결과는 `<캐릭터>.AnimSaves.<이름>`(KeyframeSequence). 테스트는 `KeyframeSequenceProvider:RegisterKeyframeSequence(ks)`(스튜디오 전용), 본편은 업로드한 애니메이션 ID를 쓴다.

주의:
- **아바타 아이템(옷·액세서리)은 내보내기 권한이 막혀 있다.** 캐릭터는 스튜디오에 두고 **동작만 왕복**한다.
- Motor6D 캐릭터에 Animator가 없으면 손이 안 움직인다. Animator를 만든다.
- 장면 시간에 맞출 때는 `track.TimePosition = t`로 고정한다.

## 2. 걸음걸이에 맞춰 같이 흔들리는 카메라
**왜:** 카메라가 매끈하게 따라가기만 하면 게임 화면 같다. 사람이 들고 같이 뛰는 느낌을 넣으면 영화처럼 보인다.

파일(`code/`):
| 파일 | 넣는 곳 | 역할 |
|---|---|---|
| `CameraShaker.luau` | ReplicatedStorage (ModuleScript, 이름 `CameraShaker`) | 흔들림 엔진(프리셋 포함) |
| `RunTestCam.client.luau` | StarterPlayerScripts (LocalScript) | 걸음에 맞춘 카메라 |
| `RunTest.server.luau` | ServerScriptService (Script) | 캐릭터를 A↔B로 걷다 뛰게 하는 테스트 |

켜기: ReplicatedStorage 속성 `RunTest = true` → Play. 세기는 속성 `ShakeScale`(0~2).

원리(한 프레임 안에서 계산):
1. **뛰는 촬영기사 흔들림**(RunHandheld): 속도에 비례해 세기·거칠기를 키운다(속도 16 = 100%).
2. **발 디딜 때 쿵**(Footstep): 발이 가장 낮은 점을 찍을 때마다 한 번. 속도 6 이상, 0.12초 간격.
3. **숨쉬기 흔들림**(HandheldCamera 35%): 서 있어도 항상.
- 머리 따라가기 20%, 위치는 `Lerp(1-exp(-dt*5))`, 피사계 심도 초점은 매 프레임 거리로.
- **꿀팁:** 흔들림 계산은 한 곳에서만. `cam.CFrame = 기본카메라 * shaker:_update(dt)`. BindToRenderStep을 두 개 만들면 덜덜 떨린다.
- 착지·폭발은 `shaker:Shake(CameraShaker.Presets.Explosion())`.

## 3. 얼굴을 머리 곡면에 입히기
**왜:** 머리 앞에 평평한 판(SurfaceGui)을 세우면 고개를 돌릴 때 스티커처럼 떠 보인다.

방법(`code/FaceDecal.luau`):
1. 원래 얼굴 Decal을 숨긴다. 얼굴이 그려진 헤어·헬멧은 숨기거나 바꾼다.
2. Head를 복제해 `Eyes`, `Mouth` 파트를 만든다. SpecialMesh만 남기고, 스케일을 눈 **+0.6%**, 입 **+1.2%** 키운다. Transparency 1, WeldConstraint로 Head에 고정.
3. 표정마다 Decal(Face=Front)을 **미리 전부** 붙이고 Transparency 1, `PreloadAsync`.
4. 표정 바꾸기는 **Transparency 0/1로만**. 한 종류(눈/입)에 정확히 한 장만 0. 이미지 ID를 바꿔 끼우면 잠깐 비어 보인다.

이미지: 512×512 투명 PNG, 눈·입 따로. 눈 중심 (0.5, 0.56) 폭 0.82, 입 중심 (0.5, 0.82) 폭 0.48.
연기: 대사 한 줄에 눈 1개, 2.5~5초마다 깜빡임 0.12초(새 표정 뒤 1.3초는 금지). 입은 말하는 동안 0.1초마다 ah → ah_small → oo → ah_small → ah → smile, 0.62초마다 마지막 0.1초는 flat.
눈썹이 한쪽만 그려진 눈 이미지는 다른 것으로 바꾼다. EditableImage 합성 이미지는 클래식 머리 Decal에 안 보인다.

## 4. 꿀팁 2개 (항상 지킨다)
1. **AI가 말로 못 알아들으면 그림판으로 그려서 보여 준다.** 구도·위치·카메라 방향은 동그라미·화살표 목업 한 장이 말 두 번보다 빠르다. 받은 그림의 위치를 그대로 좌표로 옮긴다.
2. **작업이 끝나면 반성시간을 갖는다.** "틀린 것 → 왜 → 다음엔 처음부터 이렇게(규칙)"를 문서로 남긴다. 같은 실수를 두 번 하지 않는다.

## 5. 보고
바꾼 것 / 확인한 것 / 남은 것(미확인)을 짧게 쓴다.
