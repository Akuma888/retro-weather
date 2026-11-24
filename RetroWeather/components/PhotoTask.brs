sub init()
    m.top.functionName = "findPhotos"
end sub

' .jpg/.jpeg/.png files in a Photos folder on the stick, or at its top level ("ext1:/", with the slash)
sub findPhotos()
    fs = CreateObject("roFileSystem")
    photos = []
    for each v in fs.GetVolumeList()
        if Left(v, 3) = "ext" and photos.count() = 0
            for each folder in [v + "/Photos", v + "/photos", v + "/PHOTOS", v + "/"]
                if photos.count() = 0
                    for each f in fs.GetDirectoryListing(folder)
                        e = LCase(f)
                        if e.EndsWith(".jpg") or e.EndsWith(".jpeg") or e.EndsWith(".png")
                            full = folder + "/" + f
                            if Right(folder, 1) = "/" then full = folder + f
                            photos.push(full)
                        end if
                    end for
                end if
            end for
        end if
    end for
    print "[PhotoFrame] found "; photos.count(); " photos"
    m.top.photos = photos
end sub
