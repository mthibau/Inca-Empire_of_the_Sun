using UnityEditor;
using UnityEngine;
[CustomEditor(typeof(Inca_BuildableArea))]
public class Inca_BuildableAreaEditor : Editor {
 bool draw;
 public override void OnInspectorGUI(){ DrawDefaultInspector(); draw=GUILayout.Toggle(draw,"Draw area","Button"); if(GUILayout.Button("Finish")) draw=false; }
 void OnSceneGUI(){ var a=(Inca_BuildableArea)target; var e=Event.current; if(draw){ HandleUtility.AddDefaultControl(GUIUtility.GetControlID(FocusType.Passive)); if(e.type==EventType.MouseDown && e.button==0&&!e.alt){ var ray=HandleUtility.GUIPointToWorldRay(e.mousePosition); float best=float.MaxValue; Vector3 p=default; foreach(var t in Terrain.activeTerrains){var c=t.GetComponent<TerrainCollider>();if(c && c.Raycast(ray,out var h,100000)&&h.distance<best){best=h.distance;p=h.point;}} var d=a.GetComponentInParent<Inca_District>();if(best<float.MaxValue && d && d.Contains(new Vector2(p.x,p.z))){Undo.RecordObject(a,"Add point");a.vertices.Add(new Vector2(p.x,p.z));EditorUtility.SetDirty(a);}e.Use();Repaint();}} }
}
