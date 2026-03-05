using System.Text.Json.Serialization;

namespace R10.Web.Models.IManageModels
{
    public class Folder : Container
    {

        [JsonPropertyName("parent_id")]
        public string? ParentId { get; set; }

        [JsonPropertyName("has_documents")]
        public bool? HasDocuments { get; set; }

        [JsonPropertyName("workspace_id")]
        public string? WorkspaceId { get; set; }

        [JsonPropertyName("workspace_name")]
        public string? WorkspaceName { get; set; }


        public List<Folder>? SubFolders { get; set; }
    }

    public class FolderResponse
    {
        [JsonPropertyName("data")]
        public Folder? Data { get; set; }
    }

    public class FoldersResponse
    {
        [JsonPropertyName("data")]
        public List<Folder>? Data { get; set; }
    }

    public class ParentFoldersResponse
    {
        [JsonPropertyName("data")]
        public List<ParentFolder>? Data { get; set; }
    }

    public class ParentFolder
    {
        [JsonPropertyName("document")]
        public int DocumentNumber { get; set; }

        [JsonPropertyName("folder")]
        public int FolderNumber { get; set; }

        [JsonPropertyName("create_date")]
        public DateTime? CreateDate { get; set; }
    }

    public class ParentFolderViewModel
    {
        public string? DocumentId { get; set; }
        public string? FolderId { get; set; }
    }
}
