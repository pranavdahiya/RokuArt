sub init()
    m.focusIndex = 0  ' 0 = USB, 1 = URL
    m.durations = [3.0, 5.0, 10.0]
    m.durationIndex = 1  ' default 5s
    m.shuffleOn = false
    m.keyboardVisible = false

    m.btnUsb = m.top.findNode("btnUsb")
    m.btnUrl = m.top.findNode("btnUrl")
    m.focusRing = m.top.findNode("focusRing")
    m.lblDuration = m.top.findNode("lblDuration")
    m.lblShuffle = m.top.findNode("lblShuffle")
    m.statusLabel = m.top.findNode("statusLabel")
    m.urlKeyboard = m.top.findNode("urlKeyboard")

    m.top.slideDuration = m.durations[m.durationIndex]
    m.top.shuffle = m.shuffleOn

    updateFocusRing()
    updateSettingsLabels()

    m.urlKeyboard.observeField("text", "onKeyboardTextChange")
end sub

sub updateFocusRing()
    if m.focusIndex = 0
        m.focusRing.translation = [608, 348]
    else
        m.focusRing.translation = [608, 498]
    end if
end sub

sub updateSettingsLabels()
    dur = m.durations[m.durationIndex]
    m.lblDuration.text = "Slide Duration: " + dur.toStr() + "s  [Up/Down to change]"
    if m.shuffleOn
        m.lblShuffle.text = "Shuffle: ON  [* to toggle]"
    else
        m.lblShuffle.text = "Shuffle: OFF  [* to toggle]"
    end if
end sub

sub setStatus(msg as String)
    m.statusLabel.text = msg
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if m.keyboardVisible
        return handleKeyboardKey(key)
    end if

    if key = "up"
        if m.focusIndex > 0
            m.focusIndex = m.focusIndex - 1
            updateFocusRing()
        else
            ' Cycle slide duration
            m.durationIndex = (m.durationIndex + 1) mod m.durations.count()
            m.top.slideDuration = m.durations[m.durationIndex]
            updateSettingsLabels()
        end if
        return true
    else if key = "down"
        if m.focusIndex < 1
            m.focusIndex = m.focusIndex + 1
            updateFocusRing()
        end if
        return true
    else if key = "OK" or key = "select"
        if m.focusIndex = 0
            browseUsb()
        else
            showUrlKeyboard()
        end if
        return true
    else if key = "back"
        ' Nothing to go back to from home
        return true
    else if key = "replay" or key = "*"
        m.shuffleOn = not m.shuffleOn
        m.top.shuffle = m.shuffleOn
        updateSettingsLabels()
        return true
    end if

    return false
end function

function handleKeyboardKey(key as String) as Boolean
    if key = "back"
        m.urlKeyboard.visible = false
        m.keyboardVisible = false
        setStatus("")
        return true
    else if key = "OK" or key = "select"
        url = m.urlKeyboard.text
        if url <> ""
            m.urlKeyboard.visible = false
            m.keyboardVisible = false
            fetchUrl(url)
        end if
        return true
    end if
    return false
end function

sub showUrlKeyboard()
    m.urlKeyboard.text = ""
    m.urlKeyboard.visible = true
    m.keyboardVisible = true
    m.urlKeyboard.setFocus(true)
    setStatus("Enter image feed URL, then press OK")
end sub

sub onKeyboardTextChange()
    ' No action needed on each keystroke
end sub

sub browseUsb()
    setStatus("Scanning USB drive...")

    imageList = []
    extensions = [".jpg", ".jpeg", ".png", ".gif"]

    ' Try ext1 and ext2 mount points
    drives = ["ext1:/", "ext2:/"]
    for each drive in drives
        if scanDirectory(drive, imageList, extensions) then
            ' found some images
        end if
    end for

    if imageList.count() = 0
        setStatus("No images found on USB drive. Make sure drive is connected.")
    else
        setStatus("Found " + imageList.count().toStr() + " images. Loading slideshow...")
        m.top.imageList = imageList
    end if
end sub

function scanDirectory(path as String, imageList as Object, extensions as Object) as Boolean
    fs = CreateObject("roFileSystem")
    items = fs.GetDirectoryListing(path)
    if items = invalid then return false

    found = false
    for each item in items
        fullPath = path + item
        if fs.Exists(fullPath)
            if fs.IsDirectory(fullPath)
                ' Recurse into subdirectory (add trailing slash)
                if not right(fullPath, 1) = "/"
                    fullPath = fullPath + "/"
                end if
                subFound = scanDirectory(fullPath, imageList, extensions)
                if subFound then found = true
            else
                lowerItem = LCase(item)
                for each ext in extensions
                    if right(lowerItem, len(ext)) = ext
                        imageList.push("file://" + fullPath)
                        found = true
                        exit for
                    end if
                end for
            end if
        end if
    end for
    return found
end function

sub fetchUrl(url as String)
    setStatus("Fetching image list from URL...")

    ' Create URL fetch task
    task = CreateObject("roSGNode", "UrlFetchTask")
    task.url = url
    task.observeField("response", "onUrlResponse")
    task.control = "RUN"
    m.fetchTask = task
end sub

sub onUrlResponse(event as Object)
    response = event.getData()
    if response = "" or response = invalid
        setStatus("Error: Could not fetch URL. Check network and URL.")
        return
    end if

    json = ParseJSON(response)
    if json = invalid
        setStatus("Error: Invalid JSON response.")
        return
    end if

    images = json.images
    if images = invalid or images.count() = 0
        setStatus("Error: No 'images' array found in JSON response.")
        return
    end if

    setStatus("Loaded " + images.count().toStr() + " images. Starting slideshow...")
    m.top.imageList = images
end sub
