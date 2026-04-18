sub init()
    m.top.functionName = "fetchUrl"
end sub

sub fetchUrl()
    url = m.top.url
    if url = "" or url = invalid
        m.top.response = ""
        return
    end if

    transfer = CreateObject("roUrlTransfer")
    transfer.SetUrl(url)
    transfer.EnableHostVerification(false)
    transfer.EnablePeerVerification(false)
    transfer.AddHeader("User-Agent", "RokuArt/1.0")

    response = transfer.GetToString()
    m.top.response = response
end sub
