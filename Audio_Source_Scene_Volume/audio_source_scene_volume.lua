obslua = obslua
local bit = require("bit")

-- Global variable to store current settings
local current_settings = nil

function script_description()
	return "Multi-Source Volume Manager\n\n" ..
           "1. Select an Audio Source.\n" ..
           "2. Click 'Load/Refresh Scenes'.\n" ..
           "3. Set volume levels (dB).\n\n" ..
           "The script automates ALL configured sources when you switch scenes."
end

-- Helper: Convert dB to Multiplier
function db_to_mul(db)
	if db <= -60.0 then return 0.0 end
	return 10 ^ (db / 20)
end

-- Helper: Get list of all Audio Sources
function get_audio_source_names()
    local names = {}
    local sources = obslua.obs_enum_sources()
    
    if sources ~= nil then
        for _, source in ipairs(sources) do
            local flags = obslua.obs_source_get_output_flags(source)
            if bit.band(flags, obslua.OBS_SOURCE_AUDIO) ~= 0 then
                local name = obslua.obs_source_get_name(source)
                table.insert(names, name)
            end
        end
        obslua.source_list_release(sources)
    end
    table.sort(names)
    return names
end

-- Button Callback: Forces the properties to rebuild
function refresh_clicked(props, p)
    return true -- Returning true forces a UI refresh
end

-- Dropdown Callback
function on_source_changed(props, prop, settings)
    current_settings = settings
    return true
end

-- Create the UI
function script_properties()
	local props = obslua.obs_properties_create()
	
	-- 1. DROPDOWN: Select Source
	local p_list = obslua.obs_properties_add_list(props, "selected_source", "Select Audio Source:", 
            obslua.OBS_COMBO_TYPE_LIST, obslua.OBS_COMBO_FORMAT_STRING)
    
    local source_names = get_audio_source_names()
    for _, name in ipairs(source_names) do
        obslua.obs_property_list_add_string(p_list, name, name)
    end
    obslua.obs_property_set_modified_callback(p_list, on_source_changed)

    -- 2. BUTTON: Refresh Scenes (Crucial for UI updates)
    obslua.obs_properties_add_button(props, "refresh_button", "Load / Refresh Scenes", refresh_clicked)

    -- 3. LOGIC: Check what is selected and show sliders
    local selected_source = ""
    if current_settings then
        selected_source = obslua.obs_data_get_string(current_settings, "selected_source")
    end

    if selected_source and selected_source ~= "" then
        
        obslua.obs_properties_add_text(props, "header", "--- Settings for: " .. selected_source .. " ---", obslua.OBS_TEXT_INFO)
        
        local scenes = obslua.obs_frontend_get_scenes()
        if scenes ~= nil then
            for _, scene in ipairs(scenes) do
                local scene_name = obslua.obs_source_get_name(scene)
                
                -- Unique key for saving data: dbvol__SOURCENAME__SCENENAME
                local key = "dbvol__" .. selected_source .. "__" .. scene_name
                
                -- Slider
                local p = obslua.obs_properties_add_float_slider(props, key, scene_name, -60.0, 0.0, 0.1)
                obslua.obs_property_float_set_suffix(p, " dB")
            end
            obslua.source_list_release(scenes)
        else
            obslua.obs_properties_add_text(props, "no_scenes", "No Scenes Found", obslua.OBS_TEXT_INFO)
        end
    else
        obslua.obs_properties_add_text(props, "info", "Select a source and click Refresh to edit volumes.", obslua.OBS_TEXT_INFO)
    end
	
	return props
end

function script_update(settings)
	current_settings = settings
end

-- Core Logic: Runs when Scene Changes
function on_event(event)
	if event == obslua.OBS_FRONTEND_EVENT_SCENE_CHANGED then
		local current_scene_source = obslua.obs_frontend_get_current_scene()
		if not current_scene_source then return end
		local scene_name = obslua.obs_source_get_name(current_scene_source)
		obslua.obs_source_release(current_scene_source)

        local sources = obslua.obs_enum_sources()
        if sources then
            for _, source in ipairs(sources) do
                local flags = obslua.obs_source_get_output_flags(source)
                if bit.band(flags, obslua.OBS_SOURCE_AUDIO) ~= 0 then
                    local source_name = obslua.obs_source_get_name(source)
                    
                    -- Check if a volume is set for this Source + Scene combo
                    local key = "dbvol__" .. source_name .. "__" .. scene_name
                    
                    if obslua.obs_data_has_user_value(current_settings, key) then
                        local vol_db = obslua.obs_data_get_double(current_settings, key)
                        local vol_mul = db_to_mul(vol_db)
                        obslua.obs_source_set_volume(source, vol_mul)
                    end
                end
            end
            obslua.source_list_release(sources)
        end
	end
end

function script_load(settings)
	obslua.obs_frontend_add_event_callback(on_event)
end