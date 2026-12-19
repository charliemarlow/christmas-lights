import AppKit

enum AlbumChecks {
    static func run(_ album:AlbumWindow,store:WorkshopStore,capture:(NSView,String)throws->Void) throws {
        func require(_ pass:Bool,_ text:String) throws {
            guard pass else { throw LightError("test",text) }
        }
        guard let panel=album.window as? AlbumPanel, let root=panel.contentView else { throw LightError("test","No album panel.") }
        let folder=store.root.appendingPathComponent("album")
        try Documents.privateFolder(folder)
        let initial=try store.read().revision
        let last=Album.entries.count-1
        func key(_ code:UInt16) throws {
            guard let event=NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,
                                            windowNumber:panel.windowNumber,context:nil,characters:"",charactersIgnoringModifiers:"",
                                            isARepeat:false,keyCode:code) else { throw LightError("test","No keyboard event.") }
            panel.keyDown(with:event)
        }
        album.showCard(last)
        try capture(root,"album-card")
        let png=folder.appendingPathComponent("saved.png")
        try album.write(to:png)
        try require(NSImage(contentsOf:png) != nil,"The saved card was not readable.")
        do { try album.write(to:png); throw LightError("test","Existing card was overwritten.") }
        catch let e as LightError where e.code=="cannot_create" {}
        try key(123)
        try require(album.card.index==last-1,"Left arrow did not turn the card.")
        try key(124)
        try require(album.card.index==last,"Right arrow did not turn the card.")
        album.grid.performClick(nil)
        try require(album.indexing && album.preview.isHidden,"Index button failed.")
        try capture(root,"album-index")
        var visited=[Int]()
        for i in 0..<FamilyAlbum.pages {
            try require(album.indexing && album.board.page==i,"Wrong sheet.")
            let output=folder.appendingPathComponent("page-\(i).png")
            try album.write(to:output)
            let same = try Data(contentsOf:output) == FamilyAlbum.indexPNG(page:i+1)
            try require(same && NSImage(contentsOf:output) != nil,"Index export mismatch.")
            for tile in album.board.tiles {
                let at=NSPoint(x:tile.frame.midX,y:tile.frame.midY)
                let hit=root.hitTest(album.board.convert(at,to:root))
                try require(hit === tile,"Wrong card under the pointer.")
            }
            visited += album.board.tiles.map(\.tag)
            if i+1<FamilyAlbum.pages { album.next.performClick(nil) }
        }
        try require(visited==Array(Album.entries.indices.reversed()),"Index has missing or repeated cards.")
        try require(!album.next.isEnabled,"Index exceeds page range.")
        guard let first=album.board.tiles.last else { throw LightError("test","No index entries.") }
        first.performClick(nil)
        try require(!album.indexing && album.card.index==0 && album.preview.isHidden,"First thumbnail failed.")
        album.grid.performClick(nil)
        try require(album.board.page==FamilyAlbum.pages-1,"Index did not remember the current card.")
        try key(53)
        try require(!album.indexing && album.card.index==0,"Escape did not return to the same card.")
        album.showCard(last)
        let from=try FamilyAlbum.card(last-1), to=try FamilyAlbum.card(last)
        let page=LeafTurn(first:from,last:to,backwards:false)
        var images=Set<String>()
        for fraction in [0.0,0.25,0.5,0.75,1.0] {
            guard let image=page.image(fraction),
                  let data=NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])
            else { throw LightError("test","Page fold is unavailable.") }
            images.insert(Documents.digest(data))
            try Studio.write(data,to:folder.appendingPathComponent("leaf-\(Int(fraction*100)).png"))
            if fraction==0.5 {
                album.turn.display(image)
                try capture(root,"album-turn")
                album.turn.stop()
            }
        }
        try require(images.count==5,"The page-turn sequence has duplicate frames.")
        let reverse=LeafTurn(first:to,last:from,backwards:true)
        album.turn.animate(reverse)
        RunLoop.main.run(until:Date().addingTimeInterval(0.72))
        try require(!album.turn.isPlaying && album.turn.isHidden && album.turn.frameCount>2,"Animated turn did not finish.")
        let latest=try store.read().revision
        try require(latest==initial,"Browsing changed settings.")
        print("PASS album button, card and sheet export, full index traversal, keyboard events, five distinct turn frames and reverse animation")
    }
}
