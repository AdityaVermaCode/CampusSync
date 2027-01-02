const express = require('express');
const cors = require('cors');
require('dotenv').config();

const supabase = require('./config/supabase');

const app = express();
app.use(cors());
app.use(express.json());

app.get('/api/health', (req, res) => {
    res.json({
        status: 'ok',
        service: 'CampusSync Backend',
        timestamp: new Date().toISOString()
    });
});

app.get('/api/events', async (req, res) => {
    const { data, error } = await supabase.from('events').select('*');
    if (error) return res.status(500).json({ error: error.message });
    res.json({ events: data });
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, () => {
    console.log(`CampusSync backend running on http://localhost:${PORT}`);
});