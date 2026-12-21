using System.Collections.Generic;
using UnityEngine;
#if ENABLE_INPUT_SYSTEM
using UnityEngine.InputSystem;
#endif

// Compatible with the original district fields; no replacement of existing scripts.
public class Inca_DistrictPlaytest : MonoBehaviour
{
    public Camera selectionCamera;
    [HideInInspector] public Material highlightMaterial; // legacy Inspector reference preserved, not used by ground shader.
    [Header("District outline (world meters)")]
    [Min(0.1f)] public float groundWidthMeters = 0.75f;
    [Min(0.1f)] public float groundSampleDistance = 0.5f;
    [Range(0.005f, 0.2f)] public float groundOffsetMeters = 0.05f;
    public bool allowRestoreNaturalInPlaytest = true;
    public Color commonColor = new Color(0.91f,0.83f,0.42f);
    public Color urbanColor = new Color(0.32f,0.73f,0.88f);
    public Color monumentColor = new Color(0.90f,0.61f,0.22f);
    [Header("Biome portraits")]
    public Texture2D chala, yunga, quechua, suni, puna, janca, rupaRupa, omagua;
    private Texture2D BiomePortrait(Inca_Biome biome)
    {
        switch (biome)
        {
            case Inca_Biome.Chala: return chala;
            case Inca_Biome.Yunga: return yunga;
            case Inca_Biome.Quechua: return quechua;
            case Inca_Biome.Suni: return suni;
            case Inca_Biome.Puna: return puna;
            case Inca_Biome.Janca: return janca;
            case Inca_Biome.RupaRupa: return rupaRupa;
            case Inca_Biome.Omagua: return omagua;
            default: return null;
        }
    }
    private Inca_District selected;
    private GameObject overlay;
    private Mesh borderMesh;
    private bool borderDirty;
    private Terrain[] borderTerrains;
    private TerrainData[] borderData;
    private float lastWidth, lastStep, lastOffset;
    private Material material;
    private string draft = "";
    private string status = "Clique no terreno para selecionar.";
    private Rect Panel => new Rect(12, 12, Mathf.Min(340, Screen.width - 24), Mathf.Min(selected == null ? 80 : 510, Screen.height - 24));
    private Vector2 panelScroll;
    private readonly Dictionary<Inca_District,string> names = new Dictionary<Inca_District,string>();


    void Update()
    {
        Vector2 mouse;
        bool click, cancel;
#if ENABLE_INPUT_SYSTEM
        if (Mouse.current == null) return;
        mouse = Mouse.current.position.ReadValue();
        click = Mouse.current.leftButton.wasPressedThisFrame;
        cancel = Keyboard.current != null && Keyboard.current.escapeKey.wasPressedThisFrame;
#elif ENABLE_LEGACY_INPUT_MANAGER
        mouse = Input.mousePosition;
        click = Input.GetMouseButtonDown(0);
        cancel = Input.GetKeyDown(KeyCode.Escape);
#else
        return;
#endif
        if (cancel) { Select(null); return; }
        if (Inca_PlaytestCamera.IsLooking || !click || Panel.Contains(new Vector2(mouse.x, Screen.height - mouse.y))) return;
        Camera cam = selectionCamera != null ? selectionCamera : Camera.main;
        if (cam == null) { status = "Atribua Selection Camera no Inspector."; return; }
        Ray ray = cam.ScreenPointToRay(mouse);
        float nearest = float.PositiveInfinity;
        Vector3 point = Vector3.zero;
        foreach (Terrain t in Terrain.activeTerrains)
        {
            TerrainCollider c = t.GetComponent<TerrainCollider>();
            if (c != null && c.Raycast(ray, out RaycastHit hit, 100000f) && hit.distance < nearest)
            { nearest = hit.distance; point = hit.point; }
        }
        if (float.IsPositiveInfinity(nearest)) { Select(null); return; }
        Inca_District found = null;
        foreach (var d in FindObjectsByType<Inca_District>(FindObjectsSortMode.None))
        {
            if (d.districtType == Inca_DistrictType.Nature || !Inside(d.vertices, new Vector2(point.x, point.z))) continue;
            if (found != null) { Select(null); status = "Sobreposicao: corrija os distritos no Editor."; return; }
            found = d;
        }
        Select(found);
        if (found == null) status = "Natureza - sem construcao comum.";
    }
    static bool Inside(List<Vector2> p, Vector2 q)
    {
        if (p == null || p.Count < 3) return false;
        bool inside = false;
        for (int i=0,j=p.Count-1;i<p.Count;j=i++)
        { Vector2 a=p[i],b=p[j]; if ((a.y>q.y)!=(b.y>q.y) && q.x<(b.x-a.x)*(q.y-a.y)/(b.y-a.y)+a.x) inside=!inside; }
        return inside;
    }
    void Select(Inca_District d)
    {
        ClearOverlay(); panelScroll=Vector2.zero; selected=d; status=d==null?"Nenhum distrito selecionado.":"Distrito selecionado.";
        if(d==null)return;
        draft=names.TryGetValue(d,out string n)?n:d.districtName;
        BuildOverlay(d);
    }
    void OnEnable() { TerrainCallbacks.heightmapChanged += OnHeightmapChanged; }
    void OnDisable()
    {
        TerrainCallbacks.heightmapChanged -= OnHeightmapChanged;
        ClearOverlay();
        selected = null;
        EditingName = false;
    }
    void OnHeightmapChanged(Terrain terrain, RectInt region, bool synched) { borderDirty = true; }

    void BuildOverlay(Inca_District d)
    {
        if (d.vertices == null || d.vertices.Count < 3) return;
        Shader shader = Resources.Load<Shader>("Inca_DistrictGroundOutline");
        if (shader == null) shader = Shader.Find("INCA/DistrictGroundOutline");
        if (shader == null) { status = "Missing Inca_DistrictGroundOutline shader."; return; }
        material = new Material(shader);
        Color color = d.districtType == Inca_DistrictType.Monument ? monumentColor :
                      d.districtType == Inca_DistrictType.UrbanCenter ? urbanColor : commonColor;
        color.a = 1;
        material.SetColor("_BaseColor", color);
        overlay = new GameObject("District Selection Outline");
        borderMesh = new Mesh { name = "INCA Ground Border" };
        borderMesh.MarkDynamic();
        overlay.AddComponent<MeshFilter>().sharedMesh = borderMesh;
        var renderer = overlay.AddComponent<MeshRenderer>();
        renderer.sharedMaterial = material;
        renderer.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
        renderer.receiveShadows = false;
        RefreshBorder();
    }

    void RefreshBorder()
    {
        if (!borderMesh || !selected) return;
        Inca_DistrictGroundOutline.Build(borderMesh, selected.vertices,
            groundWidthMeters, groundSampleDistance, groundOffsetMeters);
        borderTerrains = Terrain.activeTerrains;
        borderData = new TerrainData[borderTerrains.Length];
        for (int i=0;i<borderTerrains.Length;i++) borderData[i]=borderTerrains[i].terrainData;
        lastWidth=groundWidthMeters; lastStep=groundSampleDistance; lastOffset=groundOffsetMeters;
        borderDirty=false;
    }

    void LateUpdate()
    {
        if (!borderMesh) return;
        if (lastWidth!=groundWidthMeters || lastStep!=groundSampleDistance || lastOffset!=groundOffsetMeters)
            borderDirty=true;
        if (borderTerrains != null)
            for (int i=0;i<borderTerrains.Length;i++)
                if (!borderTerrains[i] || borderTerrains[i].terrainData!=borderData[i]) { borderDirty=true; break; }
        if (borderDirty) RefreshBorder();
    }

    void ClearOverlay()
    {
        if (overlay) { overlay.SetActive(false); Destroy(overlay); }
        if (borderMesh) Destroy(borderMesh);
        if (material) Destroy(material);
        overlay=null; borderMesh=null; material=null; borderTerrains=null; borderData=null; borderDirty=false;
    }
    void OnDestroy() { ClearOverlay(); }
    public static bool EditingName { get; private set; }
    void OnGUI()
    {
        GUILayout.BeginArea(Panel,GUI.skin.box);
        GUILayout.Label("INCA | District Playtest");GUILayout.Label(status);
        if(selected!=null)
        {
            panelScroll = GUILayout.BeginScrollView(panelScroll);
            Texture2D portrait = BiomePortrait(selected.biome);
            Rect imageRect = GUILayoutUtility.GetRect(1f, 180f, GUILayout.ExpandWidth(true));
            if (portrait != null) GUI.DrawTexture(imageRect, portrait, ScaleMode.ScaleToFit);
            else GUI.Box(imageRect, "Biome portrait not assigned: " + selected.biome);
            GUILayout.Label("ID: "+selected.districtID);GUILayout.Label("Type: "+selected.districtType);GUILayout.Label("Biome: "+selected.biome);
            GUILayout.Label("Area: "+selected.GetAreaHectares().ToString("F2")+" ha");
            GUILayout.Label("Name:");GUI.SetNextControlName("DistrictName");draft=GUILayout.TextField(draft,80);
            if(GUILayout.Button("Apply name")&&!string.IsNullOrWhiteSpace(draft))names[selected]=draft.Trim();
            bool ready=selected.prepared;
            GUILayout.Label(ready?"Prepared":"Natural");
            GUI.enabled=!ready;
            if(GUILayout.Button("Prepare district"))
            {
                if(Inca_DistrictPreparation.TrySetDistrict(selected,true,out string error))
                { status="District prepared."; borderDirty=true; }
                else status=error;
            }
            GUI.enabled=true;
            if(ready && allowRestoreNaturalInPlaytest && GUILayout.Button("Restore natural (test)"))
            {
                if(Inca_DistrictPreparation.TrySetDistrict(selected,false,out string error))
                { status="Natural restored."; borderDirty=true; }
                else status=error;
            }
            bool deselect = GUILayout.Button("Deselect");
            GUILayout.EndScrollView();
            if(deselect)Select(null);
        }
        GUILayout.EndArea();
        EditingName = selected != null && GUI.GetNameOfFocusedControl() == "DistrictName";
    }
}
