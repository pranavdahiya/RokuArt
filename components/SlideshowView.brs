sub init()
    m.currentIndex = 0
    m.isAOnTop = true   ' posterA is the visible one
    m.paused = false
    m.animating = false
    m.imageList = []

    m.posterA = m.top.findNode("posterA")
    m.posterB = m.top.findNode("posterB")
    m.fadeAnim = m.top.findNode("fadeAnim")
    m.slideTimer = m.top.findNode("slideTimer")
    m.osdLabel = m.top.findNode("osdLabel")

    m.top.observeField("imageList", "onImageListSet")
    m.slideTimer.observeField("fire", "onTimerFire")
    m.fadeAnim.observeField("state", "onAnimationState")
end sub

sub onImageListSet(event as Object)
    list = event.getData()
    if list = invalid or list.count() = 0 then return

    m.imageList = list

    if m.top.shuffle
        shuffleList()
    end if

    ' Set timer duration (field is in milliseconds)
    m.slideTimer.duration = int(m.top.slideDuration * 1000)

    m.currentIndex = 0
    m.isAOnTop = true
    m.animating = false

    ' Reset poster opacities
    m.posterA.opacity = 1.0
    m.posterB.opacity = 0.0

    ' Load first image into A
    m.posterA.uri = m.imageList[0]

    ' Pre-load second image into B
    if m.imageList.count() > 1
        m.posterB.uri = m.imageList[1]
    end if

    updateOsd()
    m.slideTimer.control = "start"
end sub

sub shuffleList()
    n = m.imageList.count()
    for i = n - 1 to 1 step -1
        j = int(Rnd(0) * (i + 1))
        temp = m.imageList[i]
        m.imageList[i] = m.imageList[j]
        m.imageList[j] = temp
    end for
end sub

sub onTimerFire(event as Object)
    if not m.paused and not m.animating
        advanceSlide(1)
    end if
end sub

sub advanceSlide(direction as Integer)
    if m.imageList.count() = 0 then return
    if m.animating then return

    m.animating = true
    m.slideTimer.control = "stop"

    ' Calculate next index
    m.currentIndex = (m.currentIndex + direction + m.imageList.count()) mod m.imageList.count()

    ' Load next image into the hidden poster
    if m.isAOnTop
        ' A is visible, B is hidden — load next into B
        m.posterB.uri = m.imageList[m.currentIndex]
        ' Set initial opacities for fade: A fades out, B fades in
        m.posterA.opacity = 1.0
        m.posterB.opacity = 0.0
        ' Interpolators are already configured in XML (A→0, B→1)
        ' Update interpolator targets via XML field references
        setFadeDirection(true)  ' A fades out, B fades in
    else
        ' B is visible, A is hidden — load next into A
        m.posterA.uri = m.imageList[m.currentIndex]
        m.posterB.opacity = 1.0
        m.posterA.opacity = 0.0
        setFadeDirection(false)  ' B fades out, A fades in
    end if

    updateOsd()
    m.fadeAnim.control = "start"
end sub

sub setFadeDirection(aFadesOut as Boolean)
    fadeOutA = m.top.findNode("fadeOutA")
    fadeInB = m.top.findNode("fadeInB")

    if aFadesOut
        ' A: 1→0, B: 0→1 (default from XML)
        fadeOutA.fieldToInterp = "posterA.opacity"
        fadeOutA.keyValue = "[1.0, 0.0]"
        fadeInB.fieldToInterp = "posterB.opacity"
        fadeInB.keyValue = "[0.0, 1.0]"
    else
        ' B: 1→0, A: 0→1
        fadeOutA.fieldToInterp = "posterB.opacity"
        fadeOutA.keyValue = "[1.0, 0.0]"
        fadeInB.fieldToInterp = "posterA.opacity"
        fadeInB.keyValue = "[0.0, 1.0]"
    end if
end sub

sub onAnimationState(event as Object)
    state = event.getData()
    if state = "stopped"
        ' Animation complete — finalize swap
        if m.isAOnTop
            ' A faded out, B faded in — B is now on top
            m.posterA.opacity = 0.0
            m.posterB.opacity = 1.0
            m.isAOnTop = false

            ' Pre-load next image into A (now hidden)
            nextIndex = (m.currentIndex + 1) mod m.imageList.count()
            m.posterA.uri = m.imageList[nextIndex]
        else
            ' B faded out, A faded in — A is now on top
            m.posterB.opacity = 0.0
            m.posterA.opacity = 1.0
            m.isAOnTop = true

            ' Pre-load next image into B (now hidden)
            nextIndex = (m.currentIndex + 1) mod m.imageList.count()
            m.posterB.uri = m.imageList[nextIndex]
        end if

        m.animating = false

        if not m.paused
            m.slideTimer.control = "start"
        end if
    end if
end sub

sub updateOsd()
    total = m.imageList.count()
    current = m.currentIndex + 1
    shuffleStr = ""
    if m.top.shuffle
        shuffleStr = "  [Shuffle ON]"
    end if
    pauseStr = ""
    if m.paused
        pauseStr = "  [PAUSED]"
    end if
    m.osdLabel.text = current.toStr() + " / " + total.toStr() + shuffleStr + pauseStr + "  |  Left/Right: skip  Play/Pause: pause  Back: exit"
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if not press then return false

    if key = "right" or key = "OK" or key = "select"
        advanceSlide(1)
        return true
    else if key = "left"
        advanceSlide(-1)
        return true
    else if key = "back"
        m.slideTimer.control = "stop"
        m.top.exitRequested = true
        return true
    else if key = "play" or key = "pause" or key = "playonly"
        if m.paused
            m.paused = false
            m.slideTimer.control = "start"
        else
            m.paused = true
            m.slideTimer.control = "stop"
        end if
        updateOsd()
        return true
    else if key = "up"
        ' Cycle slide duration: 3→5→10→3
        durations = [3.0, 5.0, 10.0]
        currentDur = m.top.slideDuration
        nextIndex = 0
        for i = 0 to durations.count() - 1
            if durations[i] = currentDur
                nextIndex = (i + 1) mod durations.count()
                exit for
            end if
        end for
        m.top.slideDuration = durations[nextIndex]
        m.slideTimer.duration = int(m.top.slideDuration * 1000)
        updateOsd()
        return true
    else if key = "down"
        ' Toggle shuffle and reshuffle
        m.top.shuffle = not m.top.shuffle
        if m.top.shuffle
            ' Reshuffle keeping current image first
            currentUri = m.imageList[m.currentIndex]
            shuffleList()
            ' Find shuffled position of current image and move to front
            for i = 0 to m.imageList.count() - 1
                if m.imageList[i] = currentUri
                    temp = m.imageList[0]
                    m.imageList[0] = m.imageList[i]
                    m.imageList[i] = temp
                    m.currentIndex = 0
                    exit for
                end if
            end for
        end if
        updateOsd()
        return true
    end if

    return false
end function
