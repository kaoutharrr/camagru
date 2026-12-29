require("dotenv").config()

const {Pool} = require("pg")
const user= process.env.POSTGRES_USER
const password=process.env.POSTGRES_PASSWORD
const db=process.env.POSTGRES_DB
const pool = new Pool({host :"127.0.0.1",port: 5432,user,
     password, database:db} )

module.exports = pool