using System;
using System.Collections.Generic;
using System.Text;

namespace R10.Core.DTOs
{
    public class DocumentVerificationSearchCriteriaDTO
    {
        // NOTE: Order of the fields must match stored procedure
        //Shared filters
        public string? SystemTypes { get; set; }
        public string? DocName { get; set; }
        public string? DocCreatedBy { get; set; }
        public DateTime? FromUploadedDate { get; set; }
        public DateTime? ToUploadedDate { get; set; }
        public string? ActionType { get; set; }
        public string? Responsible { get; set; }
        public bool? HasResponsible { get; set; }
        public bool? CheckAct { get; set; }

        //Action tab filters
        public bool? IsVerified { get; set; }
        public string? ActCreatedBy { get; set; }
        public DateTime? FromActDateCreated { get; set; }
        public DateTime? ToActDateCreated { get; set; }
        public DateTime? FromDueDate { get; set; }
        public DateTime? ToDueDate { get; set; }
        public string? Attorney { get; set; }
        public string? FilterAtty { get; set; }


        public string? SortCol { get; set; }

        public string? SortOrder { get; set; }

        public int? MaximumRows { get; set; }

        public int? StartRowIndex { get; set; }

        public string? TargetData { get; set; } = "docList";

        public string? UserName { get; set; }
    }
}
