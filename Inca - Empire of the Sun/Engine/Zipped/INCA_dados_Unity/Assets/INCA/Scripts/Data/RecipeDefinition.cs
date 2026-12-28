using System;
using System.Collections.Generic;
using UnityEngine;

namespace Inca.Data
{
    [Serializable]
    public class Ingredient
    {
        public List<ResourceDefinition> options = new();   // qualquer uma serve
        public int amount = 1;
    }

    public class RecipeDefinition : ScriptableObject
    {
        public ResourceDefinition output;
        public int outputAmount = 1;
        public string workshop;
        public bool requiresWater;
        public List<Ingredient> inputs = new();
    }
}
