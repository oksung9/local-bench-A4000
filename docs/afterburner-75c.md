# Limiting the GPU to 75 °C with MSI Afterburner / MSI Afterburner로 GPU 온도 75°C 제한 걸기

**[English](#english) | [한국어](#한국어)**

---

## English

When you run the model for a long time (long contexts, or coding agents that work for hours), the GPU stays hot the whole time.
With a 75 °C temperature limit, the GPU lowers its own clocks when it reaches 75 °C so that it stays around that temperature.
In exchange, generation speed may drop. The speeds in the README were measured without a temperature limit.

### 1. Download and install

- Download it from the official page: <https://www.msi.com/Landing/afterburner/graphics-cards>
  - It works with NVIDIA cards that are not made by MSI.
  - Do not use installers from anywhere other than the official page.
- **RivaTuner Statistics Server**, offered during setup, shows temperatures on top of games. You can untick it if you don't need it.

### 2. Set the limit to 75 °C

1. Open MSI Afterburner.
2. Find the **Power Limit (%)** and **Temp. Limit (°C)** sliders. Where they are depends on the skin.
3. If the **chain (Link) icon** next to them is on, the two sliders move together. Click it to unlink them, then set **only Temp. Limit to 75**.
4. Click **Apply (✓)**.
5. Click **Save (disk icon)**, then click profile slot **1**.
6. Make it apply every time Windows starts:
   - Turn on the **Startup** (Windows logo) button on the main screen. It means "apply these settings at boot".
   - In **Settings (gear) → General**, turn on **Start with Windows** and **Start minimised**.

### 3. Check that it works

1. Start the server with `run.bat`, then send a few long questions in the web UI to keep the GPU busy for a few minutes.
2. In Afterburner's graphs, if **GPU temperature** stops rising around 75 °C while the **Core clock** goes down, the limit is working.
3. You can also check it in PowerShell. This prints temperature, clock and power every 5 seconds; press Ctrl+C to stop.

   ```powershell
   nvidia-smi --query-gpu=temperature.gpu,clocks.sm,power.draw --format=csv -l 5
   ```

### 4. If the Temp. Limit slider is locked

On workstation cards such as the RTX A4000, the Temp. Limit slider may be greyed out depending on the card or driver.
We have not been able to check on an A4000 whether this slider is unlocked. If it is locked, use one of these instead.

- **Lower the power limit (Afterburner):** less power means lower temperature. Start at 70–80% and adjust while watching the temperature as in step 3.
- **Set a target temperature with nvidia-smi:** run this in an administrator PowerShell. If the card does not support it, you get an error and nothing changes.

  ```powershell
  nvidia-smi -gtt 75
  ```

- **Set a power limit with nvidia-smi:** first check the allowed range (Min/Max Power Limit), then give a value in watts inside that range, as administrator.

  ```powershell
  nvidia-smi -q -d POWER
  ```

  ```powershell
  nvidia-smi -pl 110
  ```

Whether values set with nvidia-smi survive a reboot depends on the card and driver. Check again with step 3 after rebooting.

### Notes

- The temperature limit is a **target** the GPU tries to hold. The card's own overheat protection (throttling, shutdown) keeps working separately.
- This guide only covers settings that **lower** temperature and power. Do not overclock (raise clocks or voltage).
- MSI Afterburner is distributed by MSI. This repository is not affiliated with MSI.

---

## 한국어

모델을 오래 돌리면(긴 문맥, 코딩 에이전트처럼 몇 시간씩 이어지는 작업) GPU가 계속 뜨거운 상태로 있습니다.
온도 제한을 75°C로 걸면, GPU가 75°C에 닿을 때 스스로 클럭을 낮춰서 그 근처를 넘지 않게 합니다.
대신 그만큼 생성 속도가 떨어질 수 있습니다. README의 속도는 온도 제한 없이 잰 값입니다.

### 1. 받기와 설치

- 공식 페이지에서 받으세요: <https://www.msi.com/Landing/afterburner/graphics-cards>
  - MSI 카드가 아니어도 NVIDIA 카드라면 쓸 수 있습니다.
  - 공식 페이지가 아닌 곳에서 받은 설치 파일은 쓰지 마세요.
- 설치 중에 나오는 **RivaTuner Statistics Server**는 게임 화면 위에 온도를 띄우는 도구입니다. 필요 없으면 체크를 풀어도 됩니다.

### 2. 75°C로 맞추기

1. MSI Afterburner를 엽니다.
2. **Power Limit (%)**와 **Temp. Limit (°C)** 슬라이더를 찾습니다. 화면 모양(스킨)에 따라 위치가 다릅니다.
3. 두 슬라이더 옆의 **사슬(Link) 아이콘**이 켜져 있으면 두 값이 함께 움직입니다. 눌러서 연결을 풀고 **Temp. Limit만 75**로 내립니다.
4. **적용(✓)** 버튼을 누릅니다.
5. **저장(디스크 모양)** 버튼을 누른 다음 프로필 번호 **1**을 누릅니다.
6. Windows를 켤 때마다 적용되게 합니다.
   - 메인 화면의 **Startup**(Windows 로고) 버튼을 켭니다. "부팅할 때 이 설정을 적용"한다는 뜻입니다.
   - **설정(톱니바퀴) → 일반**에서 **Windows와 함께 시작**과 **최소화 상태로 시작**을 켭니다.

### 3. 잘 걸렸는지 확인하기

1. `run.bat`으로 서버를 띄우고, 웹 화면에서 긴 질문을 몇 번 보내 GPU를 몇 분 동안 바쁘게 만듭니다.
2. Afterburner의 그래프에서 **GPU 온도**가 75°C 근처에서 더 오르지 않고 **Core clock**이 내려가면 적용된 것입니다.
3. PowerShell로도 볼 수 있습니다. 5초마다 온도, 클럭, 전력을 찍고, Ctrl+C로 멈춥니다.

   ```powershell
   nvidia-smi --query-gpu=temperature.gpu,clocks.sm,power.draw --format=csv -l 5
   ```

### 4. Temp. Limit 슬라이더가 잠겨 있을 때

RTX A4000 같은 워크스테이션 카드는 카드나 드라이버에 따라 Temp. Limit 슬라이더가 회색으로 잠겨 있을 수 있습니다.
A4000에서 이 슬라이더가 열리는지는 아직 직접 확인하지 못했습니다. 잠겨 있으면 아래 방법을 쓰세요.

- **전력 제한 낮추기 (Afterburner):** Power Limit를 낮추면 전력이 줄어서 온도도 내려갑니다. 70~80%부터 시작해 위 3번처럼 온도를 보며 조절하세요.
- **nvidia-smi로 목표 온도 걸기:** 관리자 권한 PowerShell에서 실행합니다. 카드가 지원하지 않으면 오류가 나고 아무것도 바뀌지 않습니다.

  ```powershell
  nvidia-smi -gtt 75
  ```

- **nvidia-smi로 전력 제한 걸기:** 먼저 바꿀 수 있는 범위(Min/Max Power Limit)를 확인한 뒤, 그 안의 값(W)을 관리자 권한으로 줍니다.

  ```powershell
  nvidia-smi -q -d POWER
  ```

  ```powershell
  nvidia-smi -pl 110
  ```

nvidia-smi로 바꾼 값이 재부팅 뒤에도 남는지는 카드와 드라이버마다 다릅니다. 재부팅한 뒤에 3번 방법으로 다시 확인하세요.

### 주의

- 온도 제한은 GPU가 맞추려는 **목표값**입니다. 과열을 막는 카드 자체 보호 기능(감속, 꺼짐)은 이와 별개로 계속 동작합니다.
- 이 안내는 온도와 전력을 **낮추는** 설정만 다룹니다. 클럭이나 전압을 올리는 오버클럭은 하지 마세요.
- MSI Afterburner는 MSI가 배포하는 프로그램입니다. 이 저장소는 MSI와 관계가 없습니다.
