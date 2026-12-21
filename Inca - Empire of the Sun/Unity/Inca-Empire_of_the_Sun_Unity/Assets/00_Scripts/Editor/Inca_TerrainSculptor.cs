using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;
using System.Collections.Generic;
using System.Linq;

public class Inca_TerrainSculptor : EditorWindow
{
    enum Operation { Flatten, Cut, Fill }
    const string Root = "Assets/01_Cusco/Terrain_States";
    Operation mode;
    float elevation = 125f, transition = 2f;
    bool drawing, sampling;
    [SerializeField] Inca_District district;
    readonly List<Vector2> points = new List<Vector2>();
    Terrain[] Tiles => Terrain.activeTerrains.Where(t => t.name.StartsWith("Cusco_X")).OrderBy(t => t.name).ToArray();
    string Path(Terrain t, bool prepared) => Root + (prepared ? "/Prepared/" : "/Natural/") + t.name + ".asset";
    TerrainData State(Terrain t, bool prepared) => AssetDatabase.LoadAssetAtPath<TerrainData>(Path(t, prepared));
    bool Ready => Tiles.Length == 4 && Tiles.Select(t=>t.name).Distinct().Count()==4 && Tiles.All(t => State(t,false) != null && State(t,true) != null);
    bool Prepared => Ready && Tiles.All(t => t.terrainData == State(t,true));
    [MenuItem("INCA/Terrain/Sculptor")]
    static void Open() => GetWindow<Inca_TerrainSculptor>("INCA Sculptor V3");
    void OnEnable() => SceneView.duringSceneGui += SceneGUI;
    void OnDisable() => SceneView.duringSceneGui -= SceneGUI;
    void Folder(string parent, string name) { if (!AssetDatabase.IsValidFolder(parent+"/"+name)) AssetDatabase.CreateFolder(parent,name); }
    void Initialize()
    {
        var tiles = Tiles;
        if (tiles.Length != 4 || tiles.Select(t=>t.name).Distinct().Count()!=4 || tiles.Any(t=>t.terrainData==null)) { Debug.LogError("INCA: expected four uniquely named Cusco_X tiles."); return; }
        if (tiles.Any(t=>State(t,false)!=null || State(t,true)!=null)) { Debug.LogError("INCA: existing state assets found. Do not overwrite; inspect Terrain_States."); return; }
        if (!EditorUtility.DisplayDialog("INCA", "Confirm all four current terrains are original Natural terrain.","Initialize","Cancel")) return;
        Folder("Assets/01_Cusco","Terrain_States"); Folder(Root,"Natural"); Folder(Root,"Prepared");
        foreach(var t in tiles) foreach(bool p in new[]{false,true}) {
            var copy = Instantiate(t.terrainData); copy.name=t.name; AssetDatabase.CreateAsset(copy,Path(t,p));
        }
        AssetDatabase.SaveAssets(); Show(false);
    }
    void Show(bool prepared)
    {
        if(!Ready) return;
        Undo.IncrementCurrentGroup(); int group=Undo.GetCurrentGroup(); Undo.SetCurrentGroupName("INCA Terrain State");
        foreach(var t in Tiles) {
            var data=State(t,prepared); Undo.RecordObject(t,"INCA Terrain State"); t.terrainData=data;
            var c=t.GetComponent<TerrainCollider>(); if(c!=null){Undo.RecordObject(c,"INCA Terrain State"); c.terrainData=data;}
            t.Flush(); EditorUtility.SetDirty(t); EditorSceneManager.MarkSceneDirty(t.gameObject.scene);
        }
        Undo.CollapseUndoOperations(group); SceneView.RepaintAll(); Repaint();
    }
    void OnGUI()
    {
        if(EditorApplication.isPlayingOrWillChangePlaymode){EditorGUILayout.HelpBox("Exit Play Mode.",MessageType.Warning);return;}
        EditorGUILayout.LabelField("Persistent Terrain States / V3",EditorStyles.boldLabel);
        EditorGUILayout.LabelField("Cusco tiles",Tiles.Length.ToString());
        if(!Ready){if(GUILayout.Button("Initialize Terrain States")) Initialize(); return;}
        EditorGUILayout.LabelField("Editor preview",Prepared?"Prepared (all)":Tiles.All(t=>t.terrainData==State(t,false))?"Natural (all)":"Mixed / original");
        if(GUILayout.Button("Show Natural Terrain")) Show(false);
        if(GUILayout.Button("Show Prepared Terrain")) Show(true);
        if(GUILayout.Button("Save Prepared Terrain")){AssetDatabase.SaveAssets(); Debug.Log("INCA: terrain assets saved. Save scene with Ctrl+S.");}
        if(GUILayout.Button("Configure Playtest Terrain States")) ConfigurePlaytest();
        EditorGUILayout.Space();
        EditorGUILayout.LabelField("District authoring",EditorStyles.boldLabel);
        var next=(Inca_District)EditorGUILayout.ObjectField("Target District",district,typeof(Inca_District),true);
        if(next!=district) SetDistrict(next);
        if(GUILayout.Button("Use Selected District"))
            SetDistrict(Selection.activeGameObject ? Selection.activeGameObject.GetComponentInParent<Inca_District>() : null);
        if(!ValidDistrict)
        {
            EditorGUILayout.HelpBox("Choose a developable district with at least three boundary vertices.",MessageType.Info);
            return;
        }
        EditorGUILayout.LabelField(district.districtID+" | "+district.districtName);
        mode=(Operation)EditorGUILayout.EnumPopup("Operation",mode);
        elevation=EditorGUILayout.FloatField("Target Elevation (m)",elevation);
        transition=Mathf.Max(0,EditorGUILayout.FloatField("Edge Transition (m)",transition));
        EditorGUILayout.LabelField("Vertices",points.Count.ToString());
        if(GUILayout.Button("Draw Polygon")){drawing=true;sampling=false;}
        if(GUILayout.Button("Finish Drawing")){drawing=false;SceneView.RepaintAll();}
        if(GUILayout.Button("Use District Boundary")){points.Clear();points.AddRange(district.vertices);drawing=false;sampling=false;SceneView.RepaintAll();}
        if(GUILayout.Button("Remove Last Vertex") && points.Count>0){points.RemoveAt(points.Count-1);SceneView.RepaintAll();}
        if(GUILayout.Button("Clear Polygon")){points.Clear();drawing=false;sampling=false;SceneView.RepaintAll();}
        if(GUILayout.Button("Sample Terrain Elevation")){sampling=true;drawing=false;}
        using(new EditorGUI.DisabledScope(!Prepared || drawing || points.Count<3))
            if(GUILayout.Button("Apply Sculpt")) Apply();
        EditorGUILayout.HelpBox("Sculpt in Prepared preview only. The target polygon is clipped to Target District. Natural assets remain untouched. Play Mode starts Natural except districts marked Prepared.",MessageType.Info);
        if(GUILayout.Button("Reset Selected District Heights") && EditorUtility.DisplayDialog("Reset district", "Discard Prepared height changes in "+district.districtID+" only?", "Reset district", "Cancel"))
            ResetDistrict();
        if(GUILayout.Button("Reset ALL Prepared Heights") && EditorUtility.DisplayDialog("Reset ALL", "Discard all prepared HEIGHT changes for all four tiles? This is not needed to use V3.", "Reset ALL", "Cancel"))
            ResetPrepared();
    }

    bool ValidDistrict => district && district.districtType!=Inca_DistrictType.Nature &&
                          district.vertices!=null && district.vertices.Count>=3;

    void SetDistrict(Inca_District next)
    {
        if(district==next)return;
        district=next; points.Clear(); drawing=false; sampling=false;
        SceneView.RepaintAll(); Repaint();
    }

    void ConfigurePlaytest()
    {
        if(!Ready)return;
        var existing=Object.FindObjectsByType<Inca_TerrainStateController>(FindObjectsInactive.Include,FindObjectsSortMode.None);
        if(existing.Length>1){Debug.LogError("INCA: more than one Terrain State Controller; keep just one.");return;}
        var entries=Tiles.Select(t=>new Inca_TerrainStateController.Tile{
            terrain=t,natural=State(t,false),prepared=State(t,true)
        }).ToArray();
        var controller=existing.FirstOrDefault();
        if(controller && (!controller.gameObject.activeInHierarchy || !controller.enabled))
        {Debug.LogError("INCA: enable the existing Terrain State Controller first.");return;}
        if(!controller)
        {
            var go=new GameObject("INCA Terrain States");
            // Put the new controller beside the four tiles, not in another additive scene.
            if(go.scene!=entries[0].terrain.gameObject.scene)
                UnityEngine.SceneManagement.SceneManager.MoveGameObjectToScene(go,entries[0].terrain.gameObject.scene);
            Undo.RegisterCreatedObjectUndo(go,"INCA Configure Terrain States");
            controller=Undo.AddComponent<Inca_TerrainStateController>(go);
        }
        Undo.RecordObject(controller,"INCA Configure Terrain States");
        controller.tiles=entries;
        EditorUtility.SetDirty(controller);
        EditorSceneManager.MarkSceneDirty(controller.gameObject.scene);
        if(controller.ValidateConfiguration(out string error))
            Debug.Log("INCA: Playtest Terrain States configured. Save the scene (Ctrl+S).",controller);
        else Debug.LogError("INCA: "+error,controller);
    }
    void SceneGUI(SceneView view)
    {
        if(EditorApplication.isPlayingOrWillChangePlaymode)return;
        var e=Event.current;
        if((drawing||sampling) && ValidDistrict){
            if(e.type==EventType.Layout) HandleUtility.AddDefaultControl(GUIUtility.GetControlID(FocusType.Passive));
            if(e.type==EventType.MouseDown && e.button==0 && !e.alt){
                Ray ray=HandleUtility.GUIPointToWorldRay(e.mousePosition); float nearest=float.PositiveInfinity; Vector3 p=Vector3.zero;
                foreach(var t in Tiles){var c=t.GetComponent<TerrainCollider>(); if(c!=null && c.Raycast(ray,out RaycastHit hit,100000f)&&hit.distance<nearest){nearest=hit.distance;p=hit.point;}}
                if(!float.IsInfinity(nearest)){if(sampling){elevation=p.y;sampling=false;}else if(district.Contains(new Vector2(p.x,p.z))) points.Add(new Vector2(p.x,p.z));else Debug.LogWarning("INCA: point outside Target District.");e.Use();Repaint();view.Repaint();}
            }
            if(e.type==EventType.KeyDown && e.keyCode==KeyCode.Escape){drawing=false;sampling=false;e.Use();Repaint();}
        }
        Handles.color=Color.green;
        var terrains=Tiles;
        for(int i=0;i<points.Count;i++)
        {
            if(Inca_TerrainRegion.TrySurface(terrains,points[i],out Vector3 a))
            {
                a.y+=.05f;
                Handles.SphereHandleCap(0,a,Quaternion.identity,HandleUtility.GetHandleSize(a)*.05f,EventType.Repaint);
                Handles.Label(a,"P"+(i+1));
            }
            if(points.Count<2)continue;
            Vector2 p=points[i],q=points[(i+1)%points.Count];
            int count=Mathf.Max(1,Mathf.CeilToInt(Vector2.Distance(p,q)/1f));
            for(int j=0;j<count;j++)
                if(Inca_TerrainRegion.TrySurface(terrains,Vector2.Lerp(p,q,(float)j/count),out Vector3 start) &&
                   Inca_TerrainRegion.TrySurface(terrains,Vector2.Lerp(p,q,(float)(j+1)/count),out Vector3 end))
                    Handles.DrawLine(start+Vector3.up*.05f,end+Vector3.up*.05f);
        }
    }

    static float Distance(Vector2 p,Vector2 a,Vector2 b)
    {
        Vector2 d=b-a;
        return Vector2.Distance(p,a+d*Mathf.Clamp01(Vector2.Dot(p-a,d)/Mathf.Max(d.sqrMagnitude,1e-8f)));
    }

    static float DistanceToBoundary(Vector2 p,List<Vector2> polygon)
    {
        float distance=float.PositiveInfinity;
        for(int i=0,j=polygon.Count-1;i<polygon.Count;j=i++)
            distance=Mathf.Min(distance,Distance(p,polygon[j],polygon[i]));
        return distance;
    }

    float Weight(Vector2 p)
    {
        if(!district.Contains(p) || !Inca_District.Contains(points,p)) return 0f;
        // Preserve the exact district edge even when Edge Transition is zero.
        float districtDistance=DistanceToBoundary(p,district.vertices);
        if(districtDistance<=.001f)return 0f;
        if(transition<=0f)return 1f;
        float distance=Mathf.Min(districtDistance,DistanceToBoundary(p,points));
        return Mathf.SmoothStep(0,1,Mathf.Clamp01(distance/transition));
    }

    void Apply()
    {
        if(!Prepared||!ValidDistrict||points.Count<3||float.IsNaN(elevation)||float.IsInfinity(elevation))return;
        Rect b=Inca_TerrainRegion.Bounds(points), db=Inca_TerrainRegion.Bounds(district.vertices);
        b=Rect.MinMaxRect(Mathf.Max(b.xMin,db.xMin),Mathf.Max(b.yMin,db.yMin),
            Mathf.Min(b.xMax,db.xMax),Mathf.Min(b.yMax,db.yMax));
        if(b.width<=0f||b.height<=0f){Debug.LogWarning("INCA: empty polygon or no area inside district.");return;}
        var affected=Tiles.Where(t=>Inca_TerrainRegion.Intersects(t,b)).ToArray();
        if(affected.Any(t=>elevation<t.transform.position.y||elevation>t.transform.position.y+t.terrainData.size.y))
        {Debug.LogError("INCA: elevation outside terrain range.");return;}
        Undo.IncrementCurrentGroup();int group=Undo.GetCurrentGroup();Undo.SetCurrentGroupName("INCA Sculpt District");
        int total=0;
        try
        {
            foreach(var t in affected)
            {
                TerrainData d=t.terrainData;
                RectInt r=Inca_TerrainRegion.SampleRect(t,b);
                var h=d.GetHeights(r.x,r.y,r.width,r.height);
                float target=(elevation-t.transform.position.y)/d.size.y;
                int changed=0;
                for(int z=0;z<r.height;z++)for(int x=0;x<r.width;x++)
                {
                    float old=h[z,x];
                    float goal=mode==Operation.Cut?Mathf.Min(old,target):mode==Operation.Fill?Mathf.Max(old,target):target;
                    if(old==goal)continue;
                    float w=Weight(Inca_TerrainRegion.WorldSample(t,r.x+x,r.y+z));
                    float value=Mathf.Lerp(old,goal,w);
                    if(value==old)continue;
                    h[z,x]=value;changed++;
                }
                if(changed==0)continue;
                Undo.RegisterCompleteObjectUndo(d,"INCA Sculpt District");
                d.SetHeights(r.x,r.y,h);EditorUtility.SetDirty(d);t.Flush();total+=changed;
            }
        }
        finally {Undo.CollapseUndoOperations(group);}
        AssetDatabase.SaveAssets();SceneView.RepaintAll();
        Debug.Log("INCA: "+district.districtID+" sculpted "+total+" height samples. Natural unchanged. Save scene with Ctrl+S.",district);
    }

    void ResetDistrict()
    {
        if(!Ready||!ValidDistrict)return;
        Rect bounds=Inca_TerrainRegion.Bounds(district.vertices);
        if(Tiles.Any(t=>State(t,false).heightmapResolution!=State(t,true).heightmapResolution || State(t,false).size!=State(t,true).size))
        {Debug.LogError("INCA: state dimensions mismatch.");return;}
        var neighbors=Object.FindObjectsByType<Inca_District>(FindObjectsSortMode.None)
            .Where(d=>d!=district && d.districtType!=Inca_DistrictType.Nature &&
                Inca_TerrainRegion.Touches(Inca_TerrainRegion.Bounds(d.vertices),bounds)).ToArray();
        Undo.IncrementCurrentGroup();int group=Undo.GetCurrentGroup();
        Undo.SetCurrentGroupName("INCA Reset District Heights");
        foreach(var t in Tiles.Where(t=>Inca_TerrainRegion.Intersects(t,bounds)))
        {
            var a=State(t,false);var b=State(t,true);
            RectInt r=Inca_TerrainRegion.SampleRect(t,bounds);
            var source=a.GetHeights(r.x,r.y,r.width,r.height);
            var dest=b.GetHeights(r.x,r.y,r.width,r.height);
            bool changed=false;
            for(int z=0;z<r.height;z++)for(int x=0;x<r.width;x++)
            {
                if(dest[z,x]==source[z,x])continue;
                Vector2 p=Inca_TerrainRegion.WorldSample(t,r.x+x,r.y+z);
                if(!district.Contains(p)||neighbors.Any(d=>d.Contains(p)))continue;
                dest[z,x]=source[z,x];changed=true;
            }
            if(changed)
            {
                Undo.RegisterCompleteObjectUndo(b,"INCA Reset District Heights");
                b.SetHeights(r.x,r.y,dest);EditorUtility.SetDirty(b);t.Flush();
            }
        }
        Undo.CollapseUndoOperations(group);AssetDatabase.SaveAssets();SceneView.RepaintAll();
        Debug.Log("INCA: Prepared heights reset for "+district.districtID+".",district);
    }
    void ResetPrepared(){if(!Ready)return;Undo.IncrementCurrentGroup();int group=Undo.GetCurrentGroup();foreach(var t in Tiles){var a=State(t,false);var b=State(t,true);if(a.heightmapResolution!=b.heightmapResolution || a.size!=b.size){Debug.LogError("INCA: resolution mismatch.");return;}}foreach(var t in Tiles){var a=State(t,false);var b=State(t,true);int n=a.heightmapResolution;Undo.RegisterCompleteObjectUndo(b,"Reset Prepared Heights");b.SetHeights(0,0,a.GetHeights(0,0,n,n));EditorUtility.SetDirty(b);t.Flush();}Undo.CollapseUndoOperations(group);AssetDatabase.SaveAssets();SceneView.RepaintAll();}
}
