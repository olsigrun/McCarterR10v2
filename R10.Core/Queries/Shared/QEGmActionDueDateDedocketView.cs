using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.Text;

namespace R10.Core.Queries.Shared
{
    public class QEGmActionDueDateDedocketView
    {
        public int MatId { get; set; }
        public int ActId { get; set; }
        public string? CaseNumber { get; set; }
        public string? CountryCodes { get; set; }
        public string? CountryNames { get; set; }
        public string? SubCase { get; set; }
        public string? MatterType { get; set; }
        public string? MatterTitle { get; set; }
        public string? MatterStatus { get; set; }
        public DateTime? MatterStatusDate { get; set; }
        public string? Client { get; set; }
        public string? ClientName { get; set; }
        public string? ClientRef { get; set; }
        public string? Agent { get; set; }
        public string? AgentName { get; set; }
        public string? ReferenceNumber { get; set; }
        public string? AgreementType { get; set; }
        public DateTime? EffectiveOpenDate { get; set; }
        public DateTime? TerminationEndDate { get; set; }
        public string? ActionType { get; set; }
        public DateTime BaseDate { get; set; }
        public DateTime? ResponseDate { get; set; }
        public string? Responsible { get; set; }
        public string? ActionRemarks { get; set; }
        public string? CreatedBy { get; set; }
        public string? UpdatedBy { get; set; }
        public DateTime? DateCreated { get; set; }
        public DateTime LastUpdate { get; set; }
        public string? DateToday { get; set; }
        public DateTime? DateTimeToday { get; set; }

        public int DDId { get; set; }
        public string? ActionDue { get; set; }
        public DateTime DueDate { get; set; }
        public string? Indicator { get; set; }
        public DateTime? DateTaken { get; set; }
        public string? DueDateRemarks { get; set; }

        public int DeDocketId { get; set; }
        public string? Instruction { get; set; }
        public string? InstructedBy { get; set; }
        public string? DedocketRemarks { get; set; }
        public DateTime? DeDocketDateCreated { get; set; }
        public DateTime? DeDocketLastUpdate { get; set; }


    }
}
