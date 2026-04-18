sub init()
    m.top.backgroundColor = "#000000"
    showHomeScreen()
end sub

sub showHomeScreen()
    ' Remove existing children
    m.top.removeChildren(m.top.getChildren(-1, 0))

    home = m.top.createChild("HomeScreen")
    home.setFocus(true)
    home.observeField("imageList", "onImageListSet")
    m.homeScreen = home
end sub

sub onImageListSet(event as Object)
    imageList = event.getData()
    if imageList = invalid or imageList.count() = 0 then return

    slideDuration = m.homeScreen.slideDuration
    shuffle = m.homeScreen.shuffle

    ' Remove home screen
    m.top.removeChildren(m.top.getChildren(-1, 0))
    m.homeScreen = invalid

    ' Create slideshow
    slideshow = m.top.createChild("SlideshowView")
    slideshow.imageList = imageList
    slideshow.slideDuration = slideDuration
    slideshow.shuffle = shuffle
    slideshow.setFocus(true)
    slideshow.observeField("exitRequested", "onExitRequested")
    m.slideshowView = slideshow
end sub

sub onExitRequested(event as Object)
    if event.getData() = true
        m.slideshowView = invalid
        showHomeScreen()
    end if
end sub
