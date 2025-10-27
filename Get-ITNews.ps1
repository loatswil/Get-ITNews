<#
.SYNOPSIS
    Reads IT news from select RSS Feeds.
    
.DESCRIPTION
    The cmdlet will dump RSS news feeds to the screen. 

.EXAMPLE
    Get-ITNews -days 0 -blocklist "Apple,Microsoft"
#>

Param(
        [Parameter(Mandatory=$false)]
        [array] $BlockList,

        [Parameter(Mandatory=$false)]
        [string] $Days
)

# Create an array of custom objects for RSS feed sources.
# Not all feeds work all the time it depends on their format.
# The enclosed feeds are known to work.
# Pullnews attempts to handle CDATA sections.

$Sources = @(
    [PSCustomObject]@{ type = "IT"; url = "https://feeds.bloomberg.com/technology/news.rss" },
    [PSCustomObject]@{ type = "IT"; url = "https://news.ycombinator.com/rss" },
    [PSCustomObject]@{ type = "IT"; url = "https://www.techdirt.com/feed/" },
    [PSCustomObject]@{ type = "IT"; url = "https://www.bleepingcomputer.com/feed/" },
    [PSCustomObject]@{ type = "IT"; url = "https://rss.nytimes.com/services/xml/rss/nyt/Technology.xml" },
    [PSCustomObject]@{ type = "IT"; url = "https://www.seattletimes.com/technology/feed/" }
    )
 
function PullNews($Feed) {
    [xml]$FeedXml = $Feed.Content
    $Stories = @()
    if ($FeedXml.rss.channel.title."#cdata-section") {
        $FeedTitle = $FeedXml.rss.channel.title."#cdata-section"
    } else {
        $FeedTitle = $feedxml.rss.channel.title
    }
    $Items = $feedxml.rss.channel.item
        ForEach ($Item in $Items) {
            $Story = New-Object psobject
            if($item.title."#cdata-section") {
                $Story | Add-Member title $item.title."#cdata-section"
            } else {
                $Story | Add-Member title $item.title
            }
            $Story | Add-Member FeedTitle $FeedTitle
            $Story | Add-Member link $item.link
            $pubdate = $item.pubdate | Get-Date -ErrorAction SilentlyContinue
            $Story | Add-Member pubdate $pubdate
            $Stories += $Story
        }
    $Stories = $Stories | Sort-Object pubdate -Descending | Select-Object -First 3
    $Stories
}

ForEach ($Feed in $Sources ) { 
    $RawFeed = Invoke-WebRequest $Feed.url
    $AllStories += PullNews($RawFeed)
}

if ($Blocklist) {
    foreach ($Block in $BlockList.Split(",")) {
        # Write-Host "Blocking stories with: $Block" -ForegroundColor Red
        $AllStories = $AllStories | Where-Object { $_.title -notlike "*$Block*" }
        # This kinda works, but not very well.:w

        $AllStories = $AllStories | Where-Object { $_.link -notcontains "*$Block*" }
    }
}

if ($Days) {
    $AllStories = $AllStories | Where-Object { $_.pubdate.DayOfYear -ge (Get-Date).AddDays(-$Days).DayOfYear }
    $doy = (Get-Date).AddDays(-$Days).DayOfYear
}

$AllStories = $AllStories | Sort-Object -Property pubdate -Descending

Clear-Host

$AllStories | ForEach-Object {
    Write-Host "-----------------------------"
    Write-Host "$($_.FeedTitle) " -ForegroundColor Green -NoNewline
    Write-Host "$($_.pubdate)" -ForegroundColor Yellow
    Write-Host "$($_.title)"
    Write-Host "$($_.link)"
    Write-Host ""
}
