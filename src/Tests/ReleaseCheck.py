'''
### **Purpose:**

Check validation of ``g_ScriptsVersion`` AS variable in utils.as & github latest release.

If g_ScriptsVersion is greater a new release will be deployed. otherwise fails and stops the script.

#### NOTE: This is only triggered with the ``--release`` argument
'''

import re;
import os;
import sys;
import requests;
from datetime import datetime;
from Tests.Base import *;

class ReleaseCheck( IBuilder ):

    m_ProjectVersion: str = None;
    m_GithubData: dict = {
         "version": "",
         "previous_version": "",
         "abort": True
    };

    def IsGreaterSemantic( self, old: str, new: str ) -> bool:
        '''Return whatever the semantic version "new" is greater than "old"'''

        def toArrayInt( arr: list[str] ) -> None:
            '''Convert the given "arr" to int values'''
            for index, val in enumerate(arr):
                arr[index] = int(val);
            while len(arr) < 3:
                arr.append(0);

        old = old.split( '.' );
        toArrayInt(old);
        new = new.split( '.' );
        toArrayInt(new);

        if new[0] > old[0]:
            return True;
        if new[0] == old[0]:
            if new[1] > old[1]:
                return True;
            if new[1] == old[1]:
                if new[2] > old[2]:
                    return True;

        return False;

    def ParseSemanticVersion( self, version: str ) -> tuple[int, int, int]:
        '''Parse a semantic version tag into its major, minor and patch values'''
        values = version.removeprefix( "v" ).split( '.' );
        values += [ "0" ] * ( 3 - len( values ) );
        return tuple( int( value ) for value in values[ : 3 ] );

    def GetChangelogBaseRelease( self, projectVersion: str, previousVersion: str, latestRelease: dict, releases: list[dict] ) -> dict:
        '''Return the release whose date should be used as the changelog lower bound'''
        projectMajor, projectMinor, _ = self.ParseSemanticVersion( projectVersion );
        previousMajor, previousMinor, _ = self.ParseSemanticVersion( previousVersion );

        if projectMajor == previousMajor and projectMinor == previousMinor:
            return latestRelease;

        if projectMajor == previousMajor:
            matchingReleases = [
                release for release in releases
                if self.ParseSemanticVersion( release[ "tag_name" ])[ : 2 ] == ( previousMajor, previousMinor )
            ];
        else:
            matchingReleases = [
                release for release in releases
                if self.ParseSemanticVersion( release[ "tag_name" ])[ 0 ] == previousMajor
            ];

        if not matchingReleases:
            return latestRelease;

        return max(
            matchingReleases,
            key=lambda release: self.ParseSemanticVersion( release[ "tag_name" ])
        );

    def ShouldBuild( self ) -> bool:
        return ( Builder.Type() == BuildType.Release and not "--test" in sys.argv );

    def Build( self ) -> bool:

        response: requests.Response = requests.get( f"https://api.github.com/repos/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/releases/latest" );

        if response.status_code != 200:
            self.Log( "Failed to retrieve release data from Github" );
            return False;

        releaseData: dict = response.json();


        lastTag: str = releaseData[ "tag_name" ];
        self.m_GithubData[ "previous_version" ] = lastTag;

        # Find semantic version global variable in the project
        for script in Builder.Scripts():
            regexSemVer: re.Match[str] = re.search( r"g_ScriptsVersion\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)", script.Content );
            if regexSemVer:
                self.m_ProjectVersion = ".".join( regexSemVer.groups() );
                break;

        if lastTag == self.m_ProjectVersion:

            self.Log( "Project version has not changed. Skipping release." );
            self.WriteGithubOutput();
            import sys;
            sys.exit(0);

        if self.IsGreaterSemantic( lastTag, self.m_ProjectVersion ) is False:

            self.Log( "Project version is lower than the last release at Github!." );
            return False;

        changelog: str = "";
        changelogBaseRelease: dict = releaseData;

        projectMajor, projectMinor, _ = self.ParseSemanticVersion( self.m_ProjectVersion );
        previousMajor, previousMinor, _ = self.ParseSemanticVersion( lastTag );
        if ( projectMajor, projectMinor ) != ( previousMajor, previousMinor ):
            releasesResponse: requests.Response = requests.get(
                f"https://api.github.com/repos/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/releases?per_page=100"
            );

            if releasesResponse.status_code != 200:
                self.Log( "Failed to retrieve release history from Github" );
                return False;

            changelogBaseRelease = self.GetChangelogBaseRelease(
                self.m_ProjectVersion,
                lastTag,
            releaseData,
            releasesResponse.json()
        );

        with open( os.path.join( Builder.Workspace(), "CHANGELOG.md" ), "r", encoding="utf-8" ) as fStream:

            changelog = fStream.read();

            end = len( changelog );

            # Trim changelog till find the date of the changelog base release
            dateReleased = datetime.fromisoformat( changelogBaseRelease[ "published_at" ].replace( 'Z', '' ) );

            matches = re.finditer( r'#\s+(\d{1,2})/(\d{1,2})/(\d{4})', changelog );

            for match in matches:

                dateFound = datetime( int( match.group(3) ), int( match.group(2) ), int( match.group(1) ) );

                if dateFound <= dateReleased:
                    end = match.start();
                    break;

            changelog = changelog[ : end ].strip().replace( "# ", "### " );

        with open( os.path.join( Builder.Workspace(), "release_notes.md" ), "w", encoding="utf-8" ) as fStream:
            fStream.write( f"""# {Builder.GetGithubRepository()} map scripts [Version {self.m_ProjectVersion}](https://github.com/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/tree/{self.m_ProjectVersion})

## ⚠️ Download map assets from [MEGA](https://mega.nz/folder/oYt1VYpB#Hy741Wp8-S7yFoWaeVFB4g).

## Git changes since [Version {lastTag}](https://github.com/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/tree/{lastTag}) can be found [here](https://github.com/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/compare/{lastTag}...{self.m_ProjectVersion}).

<details>
<summary>Changelog</summary>

## Full changelog can be found [here](https://github.com/Sven-Community/map-bts-rc/blob/main/CHANGELOG.md).

{changelog}

Read full change log at [here](https://github.com/Sven-Community/map-bts-rc/blob/main/CHANGELOG.md).
</details>
""" );

        #Append a final Markdown message to the configured Discord webhook
        if Builder.GetWebhook() is not None:
            gpLogFooterMessages.append( f"""# {Builder.GetGithubRepository()} map scripts [Version {self.m_ProjectVersion}](https://github.com/{Builder.GetGithubUsername()}/{Builder.GetGithubRepository()}/tree/{self.m_ProjectVersion});

## Full changelog can be found [here](https://github.com/Sven-Community/map-bts-rc/blob/main/CHANGELOG.md).

{changelog}

Read full change log at [here](https://github.com/Sven-Community/map-bts-rc/blob/main/CHANGELOG.md).""" );

        self.m_GithubData[ "abort" ] = False;
        self.m_GithubData[ "version" ] = self.m_ProjectVersion;
        self.m_GithubData[ "previous_version" ] = releaseData[ "tag_name" ];
        self.WriteGithubOutput();

        Builder.Log( f"Formating map scripts for bts_rc as version {self.m_ProjectVersion}" );

        return True;

    def WriteGithubOutput( self ):
        with open( os.environ[ "GITHUB_OUTPUT" ] if "GITHUB_OUTPUT" in os.environ else Path( "GITHUB_OUTPUT" ), 'a' ) as fStream:
            for key, value in self.m_GithubData.items():
                print( f"{key}={value}", file=fStream );

ReleaseCheck();
