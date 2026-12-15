using System;
using System.Collections.Generic;
using System.Text;
using Newtonsoft.Json;

namespace APIVerve.API.NobelPrizes
{
    /// <summary>
    /// Query options for the Nobel Prizes API
    /// </summary>
    public class NobelPrizesQueryOptions
    {
        /// <summary>
        /// The first name of the Nobel Prize winner to get information about
        /// </summary>
        [JsonProperty("firstname")]
        public string Firstname { get; set; }

        /// <summary>
        /// The last name of the Nobel Prize winner to get information about (accents optional: Schrodinger matches Schrödinger)
        /// </summary>
        [JsonProperty("lastname")]
        public string Lastname { get; set; }

        /// <summary>
        /// The category of the Nobel Prize to get information about (official names like Physiology or Medicine and Economic Sciences are accepted)
        /// </summary>
        [JsonProperty("category")]
        public string Category { get; set; }

        /// <summary>
        /// The year of the Nobel Prize to get information about
        /// </summary>
        [JsonProperty("year")]
        public int? Year { get; set; }

        /// <summary>
        /// Maximum number of laureates to return, 1 to 50. Defaults to 10, or to the whole year when year is given
        /// </summary>
        [JsonProperty("limit")]
        public int? Limit { get; set; }
    }
}
