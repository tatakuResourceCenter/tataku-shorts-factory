# roblox-blender-cam-face

타타꾸센터 DAY 4에서 보여 준 세 가지를 한 번에 받는 키트예요.

1. **로블록스 ↔ 블렌더 동작 왕복** (RBXMonkey 애드온 + 스튜디오 플러그인)
2. **걸음에 맞춰 같이 흔들리는 카메라** (`code/CameraShaker.luau`, `code/RunTestCam.client.luau`, `code/RunTest.server.luau`)
3. **머리 곡면에 붙는 얼굴** (`code/FaceDecal.luau`)

## 들어 있는 것
| 파일 | 설명 |
|---|---|
| `skill/roblox-blender-cam-face/` | 클로드 스킬. 폴더째 클로드에 올리면 위 3가지를 순서대로 도와줘요 |
| `code/` | 실제로 쓰던 코드 4개 (스킬 폴더 안에도 같은 것이 있어요) |
| `PASTE_PROMPT_블렌더카메라얼굴.txt` | 새 채팅 첫 메시지에 붙여 넣는 프롬프트 |

## 코드 넣는 곳 (로블록스 스튜디오)
| 파일 | 위치 | 종류 |
|---|---|---|
| `CameraShaker.luau` | ReplicatedStorage, 이름 `CameraShaker` | ModuleScript |
| `RunTestCam.client.luau` | StarterPlayer > StarterPlayerScripts | LocalScript |
| `RunTest.server.luau` | ServerScriptService | Script |
| `FaceDecal.luau` | 얼굴을 바꾸는 LocalScript 안에 붙여 쓰기 | 함수 |

- `RunTest`·`RunTestCam` 안의 캐릭터 이름 `YJM_0613`을 내 캐릭터 이름으로 바꿔요.
- ReplicatedStorage 속성 `RunTest`를 켜고 Play하면 캐릭터가 걷다가 뛰고, 카메라가 같이 흔들려요. 흔들림 세기는 속성 `ShakeScale`(0~2).

## 꿀팁 2개
- AI가 말로 못 알아들으면 **그림판으로 동그라미·화살표를 그려서** 보여 주세요.
- 작업이 끝나면 **반성시간**: 틀린 것 → 왜 → 다음 규칙을 남겨요.

## 주의
- 아바타 옷·액세서리는 블렌더로 내보낼 수 없어요. 캐릭터는 스튜디오에 두고 동작만 왕복해요.
- 블렌더 애드온과 스튜디오 플러그인은 각 제작자의 배포처에서 받아요. 이 키트에는 들어 있지 않아요.
