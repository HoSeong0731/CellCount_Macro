# 🔬 Bio-Formats Split Channels 기반 BrdU/DCX Double Positive 세포 자동 카운터

Bio-Formats 플러그인의 **'Split Channels'** 옵션을 활성화하여 이미지를 열 때, 자동으로 각 채널을 분리하고 **BrdU(647nm)와 DCX(488nm)가 동시에 발현된 Double Positive 세포**의 개수를 대량(Batch)으로 분석해 주는 ImageJ(Fiji) 매크로 스크립트입니다.

---

## 🌟 주요 특징 (Key Features)

- **Bio-Formats 인덱싱 최적화**: Split Channels 구동 시 첫 채널이 `C=1`이 아닌 `C=0`으로 시작하는 규칙을 반영하여 타겟 채널을 정확하게 추적합니다.
- **반자동 임계값(Threshold) 고정**: 첫 번째 이미지에서 연구자가 최적의 Threshold를 설정하면, 이후 수백 장의 이미지에 동일한 기준이 **자동으로 고정 반영**됩니다.
- **Batch Mode 지원 (속도 최적화)**: 첫 이미지 세팅 이후 스크립트가 백그라운드(`setBatchMode(true)`)에서 동작하여 UI 렌더링 부하를 없애고 분석 속도를 극대화합니다.
- **독립형 커스텀 결과 테이블**: 표준 Results 창 대신 별도의 테이블(`Summary_Results_Table`)을 생성하여 대량 분석 시 행(Row) 데이터가 꼬이거나 누락되는 현상을 완벽히 방지합니다.
- **검증용 마스크 자동 저장**: 각 파일별로 `BrdU 마스크`, `DCX 마스크`, `Double Positive 중첩 마스크`를 별도 폴더(`_masks`)에 자동 저장하여 사후 데이터 신뢰성 검증이 가능합니다.

---

## 🛠️ 분석 파라미터 구성 (Analysis Parameters)

스크립트 상단에서 실험 조건에 맞게 아래 변수들을 직접 수정할 수 있습니다.

| 변수명           | 기본값       | 설명                                                                |
| :--------------- | :----------- | :------------------------------------------------------------------ |
| `minSize`        | `50`         | 세포로 인식할 최소 입자 크기 (픽셀 단위, 노이즈 제거용)             |
| `maxSize`        | `"Infinity"` | 세포로 인식할 최대 입자 크기                                        |
| `useWatershed`   | `true`       | 다닥다닥 붙어있는 세포 경계를 쪼개주는 Watershed 알고리즘 적용 여부 |
| `saveMaskImages` | `true`       | 분석 중간 과정의 마스크 이미지 이진 파일 저장 여부                  |

---

## 🚀 사용 방법 (How to Use)

1. **Fiji(ImageJ)**를 실행합니다.
2. `Plugins > New > Macro`를 선택한 뒤 본 스크립트 코드를 붙여넣습니다.
3. **Bio-Formats 임포트 설정**에서 `Split Channels` 옵션이 켜져 있는지 확인합니다.
4. 매크로 창에서 `Run`을 누릅니다.
5. 분석할 이미지 파일들이 들어있는 **폴더를 선택**합니다.
6. **첫 번째 이미지**가 열리면 가이드 팝업에 따라 BrdU 채널과 DCX 채널의 **Threshold를 조정한 뒤 OK**를 누릅니다. (이후 이미지부터는 자동 진행)
7. 분석이 완료되면 선택한 폴더 내에 `Summary_Result.csv` 파일과 `_masks` 폴더가 생성됩니다.

---

## 📁 결과물 구조 (Output Structure)

분석이 끝나면 지정한 폴더 내에 다음과 같이 데이터가 정형화되어 저장됩니다.

```text
선택한_폴더/
├── Summary_Result.csv             # 모든 이미지의 세포 카운팅 결과 요약본
├── image1.tif
├── image2.tif
└── _masks/                        # 검증용 마스크 파일 저장 폴더
    ├── image1_BrdU_mask.tif
    ├── image1_DCX_mask.tif
    └── image1_Double_mask.tif     # 최종 겹침(AND) 영역 마스크
```
