import express from "express";

const app = express();
app.use(express.static("web"));

const port = Number(process.env.WEB_PORT || 5173);
app.listen(port, () => {
  console.log(`Web running at http://localhost:${port}`);
});
