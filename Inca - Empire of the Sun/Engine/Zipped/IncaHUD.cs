using Inca.Data;
using UnityEngine;

// HUD básico (IMGUI) para protótipo. Valores sociais e construções são provisórios.
public class IncaHUD : MonoBehaviour
{
    public GameDatabase database;
    public CornFieldTest field;

    static readonly string[] Categories = { "Moradia", "Agricultura", "Produção", "Armazéns", "Religião", "Governo" };
    static readonly string[][] Buildings =
    {
        new[] { "Wasi", "Awqa Wasi", "Kancha", "Panaka" },
        new[] { "Campo de milho", "Andenes" },
        new[] { "Incamisana", "Oficina têxtil", "Olaria" },
        new[] { "Pirwa", "Qollqa", "Tambo" },
        new[] { "Santuário", "Templo" },
        new[] { "Kallanka", "Ushnu" }
    };

    int category = -1, lastDay;
    string selected = "";
    float trust = 70, tension = 15, speed = 1;
    bool showStorage;
    StorageType tab = StorageType.Pirwa;
    Vector2 scroll;
    GUIStyle panel, title, button;
    Texture2D dark, gold, green, red;

    void Start()
    {
        if (database != null) database.ClearCache();
        if (field != null) field.showPanel = false;
    }

    void Update()
    {
        if (field == null || field.Day == lastDay) return;
        lastDay = field.Day;
        bool hunger = field.Hungry > 0;
        trust = Mathf.Clamp(trust + (hunger ? -2f : 0.2f), 0, 100);
        tension = Mathf.Clamp(tension + (hunger ? 2f : -0.3f), 0, 100);
    }

    void OnDisable() => Time.timeScale = 1;

    static Texture2D Solid(Color c)
    {
        var t = new Texture2D(1, 1);
        t.SetPixel(0, 0, c);
        t.Apply();
        return t;
    }

    void Styles()
    {
        if (panel != null) return;
        dark = Solid(new Color(0.09f, 0.07f, 0.06f, 0.93f));
        gold = Solid(new Color(0.83f, 0.62f, 0.2f));
        green = Solid(new Color(0.35f, 0.62f, 0.3f));
        red = Solid(new Color(0.72f, 0.24f, 0.18f));
        panel = new GUIStyle(GUI.skin.box) { padding = new RectOffset(8, 8, 6, 6) };
        panel.normal.background = dark;
        title = new GUIStyle(GUI.skin.label) { fontStyle = FontStyle.Bold };
        title.normal.textColor = new Color(0.95f, 0.78f, 0.35f);
        button = new GUIStyle(GUI.skin.button) { fixedHeight = 28 };
    }

    void OnGUI()
    {
        Styles();
        float s = Mathf.Max(1f, Screen.height / 720f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(s, s, 1));
        float w = Screen.width / s, h = Screen.height / s;

        TopBar(w);
        Meters(w);
        if (showStorage) Storage(w, h);
        BuildBar(w, h);
    }

    void TopBar(float w)
    {
        GUI.Box(new Rect(0, 0, w, 44), GUIContent.none, panel);
        GUI.Label(new Rect(12, 11, 90, 22), "CUSCO", title);
        if (field != null)
        {
            var corn = database != null ? database.Get("C01") : null;
            if (corn != null && corn.icon != null) GUI.DrawTexture(new Rect(100, 6, 32, 32), corn.icon.texture);
            int days = field.residents > 0 ? field.Stored / field.residents : 0;
            GUI.Label(new Rect(138, 11, 420, 22),
                $"Milho {field.Stored}   |   Comida: {days} dias   |   População {field.residents}   |   Dia {field.Day}");
        }

        string[] labels = { "II", "1x", "2x", "4x" };
        float[] speeds = { 0, 1, 2, 4 };
        for (int i = 0; i < 4; i++)
        {
            GUI.color = speed == speeds[i] ? new Color(1f, 0.8f, 0.35f) : Color.white;
            if (GUI.Button(new Rect(w - 250 + i * 38, 8, 36, 28), labels[i])) Time.timeScale = speed = speeds[i];
        }
        GUI.color = Color.white;
        if (GUI.Button(new Rect(w - 90, 8, 80, 28), "Armazém")) showStorage = !showStorage;
    }

    void Meters(float w)
    {
        float x = w / 2 - 170;
        GUI.Box(new Rect(x, 48, 340, 48), GUIContent.none, panel);
        Meter(x + 10, "Confiança do povo", trust, trust > 40 ? green : red);
        Meter(x + 175, "Tensão", tension, tension > 60 ? red : gold);
        if (field != null && field.Hungry > 0)
            GUI.Label(new Rect(x + 10, 98, 330, 22), $"ALERTA: {field.Hungry} moradores sem comida", title);
    }

    void Meter(float x, string label, float value, Texture2D fill)
    {
        GUI.Label(new Rect(x, 52, 155, 20), $"{label}  {value:0}", title);
        GUI.DrawTexture(new Rect(x, 76, 155, 10), Texture2D.grayTexture);
        GUI.DrawTexture(new Rect(x, 76, 155 * value / 100f, 10), fill);
    }

    void Storage(float w, float h)
    {
        GUILayout.BeginArea(new Rect(w - 270, 110, 260, h - 240), panel);
        GUILayout.Label("ARMAZÉM", title);
        GUILayout.BeginHorizontal();
        if (GUILayout.Button("Pirwa")) tab = StorageType.Pirwa;
        if (GUILayout.Button("Qollqa")) tab = StorageType.Qollqa;
        GUILayout.EndHorizontal();
        scroll = GUILayout.BeginScrollView(scroll);
        if (database == null) GUILayout.Label("Atribua o GameDatabase.");
        else
            foreach (var r in database.resources)
            {
                if (r.storage != tab) continue;
                GUILayout.BeginHorizontal();
                var rect = GUILayoutUtility.GetRect(24, 24, GUILayout.Width(24));
                if (r.icon != null) GUI.DrawTexture(rect, r.icon.texture);
                GUILayout.Label(r.displayName);
                GUILayout.FlexibleSpace();
                GUILayout.Label(field != null ? field.StoredOf(r).ToString() : "0");
                GUILayout.EndHorizontal();
            }
        GUILayout.EndScrollView();
        GUILayout.EndArea();
    }

    void BuildBar(float w, float h)
    {
        float barW = Categories.Length * 105 + 16, x = (w - barW) / 2;
        GUILayout.BeginArea(new Rect(x, h - 48, barW, 44), panel);
        GUILayout.BeginHorizontal();
        for (int i = 0; i < Categories.Length; i++)
            if (GUILayout.Button(Categories[i], button, GUILayout.Width(101)))
                category = category == i ? -1 : i;
        GUILayout.EndHorizontal();
        GUILayout.EndArea();

        if (category < 0) return;
        GUILayout.BeginArea(new Rect(x, h - 124, barW, 72), panel);
        GUILayout.Label(selected == "" ? Categories[category] : "Selecionado: " + selected, title);
        GUILayout.BeginHorizontal();
        foreach (var b in Buildings[category])
            if (GUILayout.Button(b, button)) selected = b;
        if (category == 1 && field != null && GUILayout.Button("Milho: " + field.ActionLabel, button))
            field.NextAction();
        GUILayout.EndHorizontal();
        GUILayout.EndArea();
    }
}
