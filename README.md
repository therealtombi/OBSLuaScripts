# OBS Lua Automation Scripts

A collection of Lua scripts designed to automate and enhance OBS Studio workflows.

## 🎛️ Multi-Source Audio Volume Manager (`multi_source_volume.lua`)

This script solves a common streaming problem: keeping audio levels balanced across different scenes. It allows you to set specific volume levels (in dB) for **any** audio source, per scene.

For example, you might want:
* **Spotify:** -10dB on "Just Chatting", but -25dB on "Gaming".
* **Microphone:** 0dB everywhere, but Muted (-60dB) on "Starting Soon".

### Features
* **Multi-Source Support:** Control Spotify, Mic, Alerts, or any other audio source independently.
* **Decibel (dB) Control:** Uses logarithmic dB sliders (-60dB to 0dB) for accurate audio mixing.
* **Selective Automation:** The script *only* affects sources you have configured. If you haven't touched the slider for a specific Source+Scene combo, the script ignores it (manual control remains).
* **Scene-Aware:** Automatically detects all scenes in your collection.

### 📥 Installation

1.  Download the file `multi_source_volume.lua` from this repository.
2.  Open **OBS Studio**.
3.  Go to **Tools** -> **Scripts**.
4.  Click the **+** (Plus) icon in the bottom left corner.
5.  Navigate to where you saved the file and select it.

### ⚙️ How to Use

1.  **Select Source:** In the Scripts window, click the "Select Audio Source" dropdown and pick the source you want to automate (e.g., "Spotify").
2.  **Load Scenes:** Click the **"Load / Refresh Scenes"** button. This is required to generate the sliders for the current source.
3.  **Set Levels:** You will see a list of your Scenes. Adjust the volume slider (dB) for each scene.
    * *-60 dB = Muted*
    * *0 dB = Max Volume*
4.  **Repeat:** To automate another source (e.g., "Microphone"), simply change the dropdown selection, click Refresh, and set the new sliders.
5.  **Done:** You can close the Scripts window. When you switch scenes, the volumes will adjust automatically.

---

## 👨‍💻 Developer Documentation

### Logic Flow

The script operates on an **Event-Driven** model. It listens for the `OBS_FRONTEND_EVENT_SCENE_CHANGED` signal. When triggered, it iterates through every available audio source in OBS, checks if a configuration key exists for that specific `[Source] + [Scene]` combination, and applies the volume if found.

### Sequence Diagram

```mermaid
sequenceDiagram
    actor User
    participant OBS as OBS Frontend
    participant Script as Lua Script (on_event)
    participant Settings as Script Settings
    participant Audio as Audio Source

    User->>OBS: Switches Scene
    OBS->>Script: Trigger SCENE_CHANGED Event
    
    Script->>OBS: Get Current Scene Name
    OBS-->>Script: "Just Chatting"
    
    Script->>OBS: Get All Audio Sources
    OBS-->>Script: ["Spotify", "Mic", "Alerts"]

    loop For Each Source
        Script->>Script: Generate Key (e.g., "dbvol__Spotify__Just Chatting")
        
        Script->>Settings: Check if User Value exists for Key
        
        alt Value Exists
            Settings-->>Script: Return dB Value (e.g., -12.5 dB)
            Script->>Script: Convert dB to Linear Multiplier
            Script->>Audio: Set Volume (Multiplier)
        else No Value Set
            Script->>Audio: Do Nothing (Keep Manual Level)
        end
    end
```

### Key Functions

* **`script_properties()`**: Dynamically builds the UI. It uses a hack (Source Dropdown + Refresh Button) to circumvent OBS Lua UI refresh limitations.
* **`db_to_mul(db)`**: Converts the logarithmic decibel value from the UI into a linear float (0.0 - 1.0) required by `obs_source_set_volume`.
    * Formula: $10^{(dB/20)}$
* **`on_event(event)`**: The main event loop. It uses `obs_data_has_user_value` to ensure we don't accidentally mute sources that haven't been configured by the user.
