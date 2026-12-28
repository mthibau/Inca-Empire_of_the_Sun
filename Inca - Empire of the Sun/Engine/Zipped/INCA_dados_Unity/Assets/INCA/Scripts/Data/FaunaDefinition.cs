using System.Collections.Generic;
using UnityEngine;

namespace Inca.Data
{
    public class FaunaDefinition : ScriptableObject
    {
        public string id;
        public string displayName;
        public bool hasBiome;
        public Biome biome;
        public List<ResourceDefinition> outputs = new();
        public bool canTransport;
        public Sprite icon;
    }
}
