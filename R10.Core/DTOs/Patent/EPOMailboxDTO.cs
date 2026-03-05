using System;
using System.Collections.Generic;
using System.ComponentModel.DataAnnotations;
using System.ComponentModel.DataAnnotations.Schema;
using System.Text;
using R10.Core.Entities;
using R10.Core.Entities.Patent;

namespace R10.Core.DTOs
{
    public class MailboxInput
    {
        [Required]
        public string? access_token { get; set; }

        [Required]
        public string? SearchField { get; set; } = "userReference";

        public int DiffTolerance { get; set; } = 1;

        [Required]
        public List<MailboxSearchInput>? SearchInputs { get; set; }
    }

    public class MailboxSearchInput
    {
        public int AppId { get; set; }
        public string? SearchStr { get; set; }        
        public List<string>? ExistingCommIds { get; set; }
    }

    public class MailboxOutput
    {
        public int AppId { get; set; }        
        public List<MailboxCommunication>? Communications { get; set; }
    }

    public class MailboxCommunication
    {
        public string? CommunicationId { get; set; }
        public DateTime? DispatchDate { get; set; }
        public List<DocumentByte>? Documents { get; set; }
    }

    public class DocumentByte
    {
        public string? FileName { get; set; }
        public byte[]? Data { get; set; }
    }
}
