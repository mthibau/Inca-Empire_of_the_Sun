using System.Collections.Generic;
using UnityEngine;

namespace Inca.Data
{
    public class ResourceDefinition : ScriptableObject
    {
        public string id;
        public string displayName;
        public ResourceCategory category;
        public ResourceTier tier;
        public StorageType storage;
        public List<Biome> biomes = new();   // vazio = ainda não definido
        public string status;
        public Sprite icon;
    }
}
