
using UnityEngine;
using UnityEngine.Splines;
using Unity.Mathematics;
using System.Collections.Generic;
using UnityEngine.Rendering;

[ExecuteAlways]
[RequireComponent(typeof(MeshFilter))]
[RequireComponent(typeof(MeshRenderer))]
public class Inca_RiverMesh : MonoBehaviour
{
    [Header("Source")]
    public SplineContainer sourceSpline;

    [Header("River Geometry")]
    [Min(0.1f)]
    public float riverWidth = 200f;

    [Min(0.01f)]
    public float segmentsPerUnit = 0.5f;

    public float heightOffset = 0f;

    [Header("Water Flow")]
    [Min(0.01f)]
    public float uvMetersPerTile = 10f;

    public bool reverseFlow = false;

    private Mesh riverMesh;

    [ContextMenu("Rebuild River Mesh")]
    public void RebuildRiverMesh()
    {
        if (sourceSpline == null)
        {
            Debug.LogWarning("Assign a Spline Container.");
            return;
        }

        List<Vector3> vertices = new List<Vector3>();
        List<Vector2> uvs = new List<Vector2>();
        List<int> triangles = new List<int>();
        List<Color> colors = new List<Color>();

        for (int s = 0; s < sourceSpline.Splines.Count; s++)
        {
            float length = sourceSpline.CalculateLength(s);

            if (length <= 0.001f)
                continue;

            int segments = Mathf.Max(
                2,
                Mathf.CeilToInt(length * segmentsPerUnit)
            );

            int startIndex = vertices.Count;

            float distance = 0f;
            Vector3 previousPosition = Vector3.zero;

            for (int i = 0; i <= segments; i++)
            {
                float t = (float)i / segments;

                sourceSpline.Evaluate(
                    s,
                    t,
                    out float3 splinePosition,
                    out float3 splineTangent,
                    out float3 splineUp
                );

                Vector3 position = (Vector3)splinePosition;
                Vector3 forward = (Vector3)splineTangent;

                forward.y = 0f;

                if (forward.sqrMagnitude < 0.000001f)
                    forward = Vector3.forward;

                forward.Normalize();

                Vector3 right = Vector3.Cross(
                    Vector3.up,
                    forward
                ).normalized;

                position.y += heightOffset;

                if (i > 0)
                {
                    distance += Vector3.Distance(
                        previousPosition,
                        position
                    );
                }

                previousPosition = position;

                Vector3 leftVertex =
                    position - right * riverWidth * 0.5f;

                Vector3 rightVertex =
                    position + right * riverWidth * 0.5f;

                vertices.Add(
                    transform.InverseTransformPoint(leftVertex)
                );

                vertices.Add(
                    transform.InverseTransformPoint(rightVertex)
                );

                float v = distance / uvMetersPerTile;

                if (reverseFlow)
                    v = -v;

                uvs.Add(new Vector2(0f, v));
                uvs.Add(new Vector2(1f, v));

                colors.Add(Color.white);
                colors.Add(Color.white);

                if (i < segments)
                {
                    int index = startIndex + i * 2;

                    triangles.Add(index);
                    triangles.Add(index + 2);
                    triangles.Add(index + 1);

                    triangles.Add(index + 1);
                    triangles.Add(index + 2);
                    triangles.Add(index + 3);
                }
            }
        }

        if (riverMesh == null)
        {
            riverMesh = new Mesh();
            riverMesh.name = "INCA Generated River Mesh";
        }

        riverMesh.Clear();
        riverMesh.indexFormat = IndexFormat.UInt32;

        riverMesh.SetVertices(vertices);
        riverMesh.SetUVs(0, uvs);
        riverMesh.SetColors(colors);
        riverMesh.SetTriangles(triangles, 0);

        riverMesh.RecalculateNormals();
        riverMesh.RecalculateTangents();
        riverMesh.RecalculateBounds();

        GetComponent<MeshFilter>().sharedMesh = riverMesh;

        Debug.Log(
            "INCA River Mesh generated. Vertices: "
            + vertices.Count
        );
    }
}