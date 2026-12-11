namespace CampusEats.Api.Models;

// Internal domain entity (never returned directly by the API).
public class MenuItem
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public decimal Price { get; set; }     // money = decimal
    public string Category { get; set; } = "";
    public bool Available { get; set; } = true;
}
