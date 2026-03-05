using R10.Core.Entities.GeneralMatter;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using R10.Core.Entities;

namespace R10.Web.Areas.GeneralMatter.ViewModels
{
    public class GMMatterDetailViewModel : GMMatterDetail
    {
        public string? ClientCode { get; set; }
        public string? ClientName { get; set; }
        public string? AgentCode { get; set; }
        public string? AgentName { get; set; }

        public string? RequiredEntities { get; set; }
        public bool IsAttorneyRequired { get; set; }

        [NotMapped]
        public string? CopyOptions { get; set; }

        public bool? IsActive { get; set; }

        public List<SysCustomFieldSetting>? SysCustomFieldSettings { get; set; }

        public string? ParentCase { get; set; }
        
        public bool IsFavorite { get; set; }
        public int FavoriteCount { get; set; }
    }
}
