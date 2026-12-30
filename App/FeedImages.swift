import SwiftUI

// The private bundle supplies stills. Only the content rectangles enter the feed.
// Coordinates are in the original 709 x 1536 capture, not screen points.
enum FeedImages {
    private static let regions:[String:(Int,CGRect)] = [
        "title":(0,CGRect(x:254,y:118,width:201,height:49)),
        "story1":(0,CGRect(x:194,y:196,width:130,height:130)),
        "story2":(0,CGRect(x:366,y:196,width:130,height:130)),
        "story3":(0,CGRect(x:539,y:196,width:130,height:130)),
        "user1":(0,CGRect(x:18,y:406,width:53,height:53)),
        "user2":(1,CGRect(x:18,y:311,width:53,height:53)),
        "user3":(2,CGRect(x:18,y:309,width:53,height:53)),
        "user5":(5,CGRect(x:18,y:216,width:53,height:53)),
        "post1":(0,CGRect(x:0,y:476,width:709,height:883)),
        "post2":(1,CGRect(x:0,y:380,width:709,height:938)),
        "post3":(2,CGRect(x:0,y:379,width:709,height:945)),
        "post4":(4,CGRect(x:0,y:326,width:709,height:883)),
        "post5":(5,CGRect(x:0,y:285,width:709,height:886)),
        "likes1":(1,CGRect(x:19,y:164,width:84,height:35)),
        "likes2":(1,CGRect(x:19,y:1396,width:60,height:35)),
        "likes4":(4,CGRect(x:19,y:1287,width:84,height:35)),
        "likes5":(5,CGRect(x:19,y:1249,width:84,height:35)),
        "suggest1":(3,CGRect(x:114,y:156,width:244,height:244)),
        "suggest2":(3,CGRect(x:566,y:156,width:143,height:244)),
        "friends1":(3,CGRect(x:127,y:454,width:87,height:34)),
        "friends2":(3,CGRect(x:573,y:454,width:87,height:34)),
        "heart":(1,CGRect(x:18,y:103,width:43,height:43)),
        "comment":(1,CGRect(x:163,y:103,width:43,height:43)),
        "repost":(1,CGRect(x:292,y:103,width:43,height:43)),
        "send":(1,CGRect(x:404,y:103,width:43,height:43)),
        "bookmark":(1,CGRect(x:648,y:103,width:43,height:43))
    ]
    private static func crop(_ sheet:Int,_ rect:CGRect) -> UIImage? {
        Media.cut("Home\(sheet)","webp",[rect]).first ?? nil
    }
    static func load(_ key:String) -> UIImage? {
        let token = key as NSString
        if let cached = Media.cache.object(forKey:token) { return cached }
        let name = String(key.dropFirst(5))
        guard let (sheet,rect) = regions[name],var image = crop(sheet,rect) else { return nil }
        // The second capture of this same frame has an unobstructed sky.
        // Use it to avoid a baked-in page counter when the carousel changes.
        if name == "post3",let sky = crop(3,CGRect(x:0,y:702,width:709,height:86)) {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let original = image
            image = UIGraphicsImageRenderer(size:rect.size,format:format).image { _ in
                original.draw(at:.zero)
                sky.draw(at:.zero)
            }
        }
        Media.cache.setObject(image,forKey:token,cost:Int(image.size.width*image.size.height)*4)
        return image
    }
}
