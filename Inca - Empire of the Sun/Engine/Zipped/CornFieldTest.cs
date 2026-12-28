using System.Collections.Generic;
using Inca.Data;
using UnityEngine;

// Teste do ciclo: preparo > cultivo > colheita > consumo.
// Todos os números são provisórios e podem ser ajustados no Inspector.
public class CornFieldTest : MonoBehaviour
{
    public GameDatabase database;
    public bool showPanel = true;   // o IncaHUD desliga este painel

    // Leitura usada pelo HUD
    public int Day => day;
    public int Hungry => hungry;
    public int Stored => corn != null ? inventory.Count(corn) : 0;
    public int StoredOf(ResourceDefinition r) => inventory.Count(r);
    public string StageName => stage.ToString();
    public string ActionLabel => stage == Stage.Vazio ? "Preparar" : stage == Stage.Preparado ? "Plantar" :
                                 stage == Stage.Maduro ? "Colher" : $"Crescendo {growth}/{growDays}";

    public void NextAction()
    {
        if (!enabled) return;
        if (stage == Stage.Vazio) Prepare();
        else if (stage == Stage.Preparado) Plant();
        else if (stage == Stage.Maduro) Harvest();
    }

    [Header("Campo")]
    public int rows = 12;
    public int columns = 20;
    public float spacing = 1.5f;

    [Header("Ciclo (provisório)")]
    public float secondsPerDay = 0.5f;
    public int growDays = 40;
    public int yieldPerPlant = 5;

    [Header("Pirwa e consumo (provisório)")]
    public int pirwaCapacity = 1000;
    public int residents = 20;

    enum Stage { Vazio, Preparado, Crescendo, Maduro }

    readonly Inventory inventory = new();
    readonly List<Transform> plants = new();
    MaterialPropertyBlock block;
    ResourceDefinition corn;
    Stage stage = Stage.Vazio;
    float timer;
    int day, growth, lost, hungry;

    void Start()
    {
        if (database != null) database.ClearCache();
        corn = database != null ? database.Get("C01") : null;
        if (corn == null)
        {
            Debug.LogError("CornFieldTest: arraste o GameDatabase para o campo Database.");
            enabled = false;
            return;
        }
        block = new MaterialPropertyBlock();
    }

    void Update()
    {
        timer += Time.deltaTime;
        if (timer < Mathf.Max(0.05f, secondsPerDay)) return;
        timer = 0;
        day++;

        if (stage == Stage.Crescendo)
        {
            growth++;
            float t = Mathf.Clamp01((float)growth / growDays);
            SetPlants(Mathf.Lerp(0.2f, 2f, t), Color.Lerp(new Color(0.4f, 0.75f, 0.2f), new Color(0.15f, 0.45f, 0.1f), t));
            if (t >= 1f)
            {
                stage = Stage.Maduro;
                SetPlants(2f, new Color(0.95f, 0.75f, 0.15f));
            }
        }

        // Cada morador consome 1 unidade de milho por dia.
        int eaten = Mathf.Min(residents, inventory.Count(corn));
        inventory.Add(corn, -eaten);
        hungry = residents - eaten;
    }

    void Prepare()
    {
        ClearPlants();
        for (int r = 0; r < rows; r++)
        for (int c = 0; c < columns; c++)
        {
            var offset = new Vector3((c - (columns - 1) / 2f) * spacing, 0, (r - (rows - 1) / 2f) * spacing);
            var p = GameObject.CreatePrimitive(PrimitiveType.Cylinder);
            Destroy(p.GetComponent<Collider>());
            p.name = "Milho_provisorio";
            p.transform.SetParent(transform);
            p.transform.position = OnGround(transform.position + offset);
            plants.Add(p.transform);
        }
        SetPlants(0.05f, new Color(0.35f, 0.22f, 0.12f));
        stage = Stage.Preparado;
    }

    void Plant()
    {
        growth = 0;
        stage = Stage.Crescendo;
    }

    void Harvest()
    {
        int harvest = plants.Count * yieldPerPlant;
        int stored = Mathf.Min(harvest, pirwaCapacity - inventory.Count(corn));
        inventory.Add(corn, stored);
        lost += harvest - stored;
        ClearPlants();
        stage = Stage.Vazio;
    }

    // height = altura total da planta em metros; a base fica no chão.
    void SetPlants(float height, Color color)
    {
        block.SetColor("_BaseColor", color);
        foreach (var p in plants)
        {
            var ground = OnGround(p.position);
            p.localScale = new Vector3(0.3f, height / 2f, 0.3f);
            p.position = ground + Vector3.up * (height / 2f);
            p.GetComponent<Renderer>().SetPropertyBlock(block);
        }
    }

    static Vector3 OnGround(Vector3 pos)
    {
        foreach (var t in Terrain.activeTerrains)
        {
            var origin = t.GetPosition();
            var size = t.terrainData.size;
            if (pos.x < origin.x || pos.x > origin.x + size.x || pos.z < origin.z || pos.z > origin.z + size.z) continue;
            pos.y = origin.y + t.SampleHeight(pos);
            break;
        }
        return pos;
    }

    void ClearPlants()
    {
        foreach (var p in plants) Destroy(p.gameObject);
        plants.Clear();
    }

    void OnGUI()
    {
        if (!showPanel) return;
        float s = Mathf.Max(1f, Screen.height / 720f);
        GUI.matrix = Matrix4x4.Scale(new Vector3(s, s, 1));

        GUILayout.BeginArea(new Rect(Screen.width / s - 280, 10, 270, 300), GUI.skin.box);
        GUILayout.Label($"Dia {day}  |  Campo: {stage}");
        if (stage == Stage.Crescendo) GUILayout.Label($"Crescimento: {growth}/{growDays}");
        if (corn.icon != null) GUILayout.Label(corn.icon.texture, GUILayout.Width(64), GUILayout.Height(64));
        GUILayout.Label($"Pirwa: {inventory.Count(corn)}/{pirwaCapacity} de {corn.displayName}");
        GUILayout.Label($"Moradores: {residents}  |  Sem comida hoje: {hungry}");
        GUILayout.Label($"Perdido por falta de espaço: {lost}");

        if (stage == Stage.Vazio && GUILayout.Button("Preparar")) Prepare();
        if (stage == Stage.Preparado && GUILayout.Button("Plantar")) Plant();
        if (stage == Stage.Maduro && GUILayout.Button("Colher")) Harvest();
        GUILayout.EndArea();
    }
}
