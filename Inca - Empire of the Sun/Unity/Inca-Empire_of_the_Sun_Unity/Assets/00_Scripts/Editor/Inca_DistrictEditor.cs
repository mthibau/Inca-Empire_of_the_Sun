using UnityEngine;
using UnityEditor;

[CustomEditor(typeof(Inca_District))]
public class Inca_DistrictEditor : Editor
{
    private bool drawing;
    private int selectedVertex = -1;

    public override void OnInspectorGUI()
    {
        DrawDefaultInspector();

        Inca_District district = (Inca_District)target;

        EditorGUILayout.Space();

        EditorGUILayout.LabelField(
            "District Area",
            district.GetAreaHectares().ToString("F2") + " ha");

        drawing = GUILayout.Toggle(
            drawing,
            "Draw District",
            "Button");

        if (GUILayout.Button("Finish Drawing"))
        {
            drawing = false;
            SceneView.RepaintAll();
        }

        if (GUILayout.Button("Remove Selected Vertex"))
        {
            if (selectedVertex >= 0 &&
                selectedVertex < district.vertices.Count)
            {
                Undo.RecordObject(district, "Remove Vertex");

                district.vertices.RemoveAt(selectedVertex);
                selectedVertex = -1;

                EditorUtility.SetDirty(district);
                SceneView.RepaintAll();
            }
        }

        if (GUILayout.Button("Clear District"))
        {
            Undo.RecordObject(district, "Clear District");

            district.vertices.Clear();
            selectedVertex = -1;

            EditorUtility.SetDirty(district);
            SceneView.RepaintAll();
        }
    }

    private void OnSceneGUI()
    {
        Inca_District district = (Inca_District)target;
        Event e = Event.current;

        if (drawing)
        {
            HandleUtility.AddDefaultControl(
                GUIUtility.GetControlID(FocusType.Passive));

            if (e.type == EventType.MouseDown &&
                e.button == 0 && !e.alt)
            {
                Ray ray = HandleUtility.GUIPointToWorldRay(
                    e.mousePosition);

                float nearest = float.MaxValue;
                Vector3 position = Vector3.zero;
                bool found = false;

                foreach (Terrain terrain in Terrain.activeTerrains)
                {
                    TerrainCollider collider =
                        terrain.GetComponent<TerrainCollider>();

                    if (collider != null &&
                        collider.Raycast(ray, out RaycastHit hit, 100000f))
                    {
                        if (hit.distance < nearest)
                        {
                            nearest = hit.distance;
                            position = hit.point;
                            found = true;
                        }
                    }
                }

                if (found)
                {
                    Undo.RecordObject(district, "Add Vertex");

                    district.vertices.Add(
                        new Vector2(position.x, position.z));

                    EditorUtility.SetDirty(district);
                    Repaint();
                }

                e.Use();
            }
        }

        for (int i = 0; i < district.vertices.Count; i++)
        {
            Vector3 position = Inca_District.GetTerrainPosition(
                district.vertices[i]);

            float size = HandleUtility.GetHandleSize(position) * 0.08f;

            Handles.color = i == selectedVertex
                ? Color.white
                : district.GetDistrictColor();

            if (Handles.Button(
                position,
                Quaternion.identity,
                size,
                size,
                Handles.SphereHandleCap))
            {
                selectedVertex = i;
                Repaint();
            }

            Handles.Label(position, "P" + (i + 1));

            if (selectedVertex == i && !drawing)
            {
                EditorGUI.BeginChangeCheck();

                Vector3 newPosition = Handles.PositionHandle(
                    position, Quaternion.identity);

                if (EditorGUI.EndChangeCheck())
                {
                    Undo.RecordObject(district, "Move Vertex");

                    district.vertices[i] =
                        new Vector2(newPosition.x, newPosition.z);

                    EditorUtility.SetDirty(district);
                }
            }
        }
    }
}