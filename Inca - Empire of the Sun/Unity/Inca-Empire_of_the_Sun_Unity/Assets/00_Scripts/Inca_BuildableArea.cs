using UnityEngine;
using System.Collections.Generic;

public class Inca_BuildableArea : MonoBehaviour
{
    public List<Vector2> vertices = new List<Vector2>();

    public bool Contains(Vector3 world)
    {
        var d = GetComponentInParent<Inca_District>();
        var p = new Vector2(world.x, world.z);
        return d != null && d.prepared &&
               d.districtType != Inca_DistrictType.Nature &&
               ContainsPoint(d.vertices, p) && ContainsPoint(vertices, p);
    }

    private static bool ContainsPoint(List<Vector2> polygon, Vector2 p)
    {
        if (polygon == null || polygon.Count < 3) return false;
        bool inside = false;
        for (int i = 0, j = polygon.Count - 1; i < polygon.Count; j = i++)
        {
            Vector2 a = polygon[j], b = polygon[i];
            Vector2 edge = b - a;
            float lengthSquared = edge.sqrMagnitude;
            if (lengthSquared > 0f)
            {
                float t = Mathf.Clamp01(Vector2.Dot(p - a, edge) / lengthSquared);
                if ((p - (a + t * edge)).sqrMagnitude <= 0.000001f) return true;
            }
            if ((a.y > p.y) != (b.y > p.y) &&
                p.x < (double)a.x + ((double)b.x - a.x) * ((double)p.y - a.y) / ((double)b.y - a.y))
                inside = !inside;
        }
        return inside;
    }

    void OnDrawGizmosSelected()
    {
        if (vertices == null || vertices.Count < 2) return;
        Gizmos.color = Color.green;
        for (int i = 0; i < vertices.Count; i++)
            Gizmos.DrawLine(Inca_District.GetTerrainPosition(vertices[i]),
                Inca_District.GetTerrainPosition(vertices[(i + 1) % vertices.Count]));
    }
}
