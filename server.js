const express = require("express")
const app = express();
const path = require("node:path")

app.use(express.static(path.join(__dirname, "public")))

app.get("/", (req,res)=>{
    res.sendFile(path.join(__dirname, "views","index.html"))
    console.log(req.headers);
    console.log(req.url, req.method)
})

app.get("/about",(req,res)=>{
    

    res.send("about camagru")
})
app.listen(3000, ()=>{
    console.log("hello")
})
