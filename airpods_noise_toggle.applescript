-- Toggle AirPods Pro between Transparency and Active Noise Cancellation
-- Triggered by Karabiner-Elements via Cmd+0.
-- Logs to ~/Library/Logs/airpods_toggle.log for troubleshooting.
--
-- Uses the "Sound" menu-bar extra (com.apple.menuextra.sound), which must be
-- enabled via Control Centre settings > Sound > "Always Show in Menu Bar".
-- macOS 26's Control Centre UI exposes no accessible names/descriptions on
-- these controls, so items are located structurally: within the scroll area,
-- the "Listening Mode" section is the checkbox run between the 2nd and 3rd
-- AXHeading. Transparency is always that section's 2nd checkbox and Noise
-- Cancellation is always its last checkbox, regardless of whether "Adaptive"
-- is present in between.
--
-- Waits below poll every 30ms instead of sleeping a fixed amount, so this
-- finishes as soon as the UI is actually ready but still tolerates a slower
-- machine (each poll loop bails out after its own maxWait cap).

set logFile to (POSIX path of (path to home folder)) & "Library/Logs/airpods_toggle.log"

on writeLog(msg)
	global logFile
	try
		do shell script "printf '%s\n' " & quoted form of msg & " >> " & quoted form of logFile
	end try
end writeLog

writeLog("---- run " & (do shell script "date"))

-- remember what had focus so we can restore it after the popover closes
set prevAppName to missing value
tell application "System Events"
	try
		set prevAppName to name of first application process whose frontmost is true
	end try
end tell

tell application "System Events"
	tell process "ControlCenter"
		set frontmost to true
		set mbItems to menu bar items of menu bar 1
		set soundItem to missing value
		repeat with mi in mbItems
			try
				if (value of attribute "AXIdentifier" of mi as text) is "com.apple.menuextra.sound" then
					set soundItem to mi
					exit repeat
				end if
			end try
		end repeat
		if soundItem is missing value then
			my writeLog("Could not find Sound menu extra (com.apple.menuextra.sound). Is 'Always Show in Menu Bar' enabled for Sound in Control Centre settings?")
			return
		end if

		-- force a clean closed state first, in case a stale popover is already open
		if (count of windows) > 0 then
			click soundItem
			set waited to 0
			repeat while (count of windows) > 0 and waited < 0.4
				delay 0.03
				set waited to waited + 0.03
			end repeat
		end if
		click soundItem
	end tell
end tell

-- poll for the panel window instead of a fixed sleep
tell application "System Events"
	tell process "ControlCenter"
		set waited to 0
		repeat while (count of windows) is 0 and waited < 1.0
			delay 0.03
			set waited to waited + 0.03
		end repeat
	end tell
end tell

tell application "System Events"
	tell process "ControlCenter"
		try
			set w to window 1
		on error
			my writeLog("Sound panel window did not open.")
			return
		end try

		-- find the scroll area (contains Output / Listening Mode / etc.)
		set scrollArea to missing value
		try
			set topGroup to group 1 of w
			set gKids to UI elements of topGroup
			repeat with gk in gKids
				if (role of gk as text) is "AXScrollArea" then
					set scrollArea to gk
					exit repeat
				end if
			end repeat
		end try
		if scrollArea is missing value then
			my writeLog("Could not find scroll area in Sound panel.")
			return
		end if

		set saKids to UI elements of scrollArea

		-- if "Listening Mode" section isn't present yet, the AirPods row may be collapsed.
		-- expand the first disclosure triangle and re-fetch.
		set headingCount to 0
		repeat with sk in saKids
			if (role of sk as text) is "AXHeading" then set headingCount to headingCount + 1
		end repeat
		if headingCount < 2 then
			repeat with sk in saKids
				if (role of sk as text) is "AXDisclosureTriangle" then
					click sk
					exit repeat
				end if
			end repeat
			set waited to 0
			repeat
				set saKids to UI elements of scrollArea
				set headingCount to 0
				repeat with sk in saKids
					if (role of sk as text) is "AXHeading" then set headingCount to headingCount + 1
				end repeat
				if headingCount >= 2 or waited >= 0.6 then exit repeat
				delay 0.03
				set waited to waited + 0.03
			end repeat
		end if

		-- walk children: after the 2nd heading (Listening Mode), collect checkboxes until the 3rd heading
		set headingCount to 0
		set listeningModeBoxes to {}
		repeat with sk in saKids
			set r to (role of sk as text)
			if r is "AXHeading" then
				set headingCount to headingCount + 1
				if headingCount is 3 then exit repeat
			else if r is "AXCheckBox" and headingCount is 2 then
				set end of listeningModeBoxes to sk
			end if
		end repeat

		if (count of listeningModeBoxes) < 2 then
			my writeLog("Could not locate Listening Mode checkboxes (found " & (count of listeningModeBoxes) & ").")
			return
		end if

		set transparencyBtn to item 2 of listeningModeBoxes
		set ancBtn to item (count of listeningModeBoxes) of listeningModeBoxes

		set ancOn to false
		try
			if (value of ancBtn as integer) = 1 then set ancOn to true
		end try

		if ancOn then
			set targetBtn to transparencyBtn
			set targetLabel to "Transparency"
		else
			set targetBtn to ancBtn
			set targetLabel to "Noise Cancellation"
		end if

		click targetBtn

		-- poll for the click to register instead of a fixed sleep
		set waited to 0
		repeat
			set gotIt to false
			try
				if (value of targetBtn as integer) = 1 then set gotIt to true
			end try
			if gotIt or waited >= 0.3 then exit repeat
			delay 0.02
			set waited to waited + 0.02
		end repeat

		my writeLog("Switched to " & targetLabel)

		key code 53
	end tell
end tell

-- restore whatever app had focus before we touched Control Centre
if prevAppName is not missing value then
	try
		tell application "System Events" to set frontmost of process prevAppName to true
		my writeLog("Restored focus to " & prevAppName)
	on error errMsg
		my writeLog("Could not restore focus to " & prevAppName & ": " & errMsg)
	end try
end if
