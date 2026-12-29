const express = require("express");
const path = require("node:path");
const pool = require("./pool")

const app = express();

app.use(express.static(path.join(__dirname, "public")));
app.use(express.urlencoded({ extended: false }));

app.get("/register", (req, res) => {
    res.sendFile(path.join(__dirname, "views", "register.html"));
});

app.post("/register", (req, res) => {
    const { username, email, password, confirmPassword } = req.body || {};
    const fields = [username, email, password, confirmPassword];

    if (fields.some(value => typeof value !== "string" || value.trim() === "")) {
        return res.status(400).json({
            error: "All fields are required"
        });
    }

    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

    if (!emailRegex.test(email.trim())) {
        return res.status(400).json({
            error: "Invalid email address"
        });
    }

    if (password.length < 8) {
        return res.status(400).json({
            error: "Password must be at least 8 characters"
        });
    }

    if (password !== confirmPassword) {
        return res.status(400).json({
            error: "Passwords do not match"
        });
    }

    res.status(200).json({
        message: "Validation successful"
    });
});

app.listen(3000, () => {
    console.log("Camagru server is running on port 3000");
});