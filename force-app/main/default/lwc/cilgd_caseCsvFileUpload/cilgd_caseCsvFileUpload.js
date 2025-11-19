import { LightningElement, track, wire, api } from 'lwc';
import {IsConsoleNavigation, getFocusedTabInfo, setTabLabel, closeTab} from 'lightning/platformWorkspaceApi';
import { NavigationMixin } from 'lightning/navigation';
import csvFileData from '@salesforce/apex/Cilgd_CaseCreationBulkUpload.csvFiledata';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Cilgd_caseCsvFileUpload extends NavigationMixin(LightningElement) {
    @track isModalOpen = true;
    currentTabId;
    showUpload = true;

    @wire(IsConsoleNavigation) isConsoleNavigation;

    connectedCallback() {
        // Set the tab label when the component is initialized
        this.setCurrentTabLabel();
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'dismissable'
        });
        this.dispatchEvent(event);
    }

    setCurrentTabLabel() {
        if (!this.isConsoleNavigation) {
            return;
        }

        getFocusedTabInfo()
            .then((tabInfo) => {
                this.currentTabId = tabInfo.tabId;
                return setTabLabel(tabInfo.tabId, 'Bulk Upload');
            })
            .catch((error) => {
                console.error('Error setting tab label: ', error);
            });
    }

    closeCurrentTab() {
        if (this.currentTabId) {
            closeTab(this.currentTabId)
                .catch((error) => {
                    console.error('Error closing tab: ', error);
                });
        }
    }

    onToggleHighlightTab(event) {
        if (!this.isConsoleNavigation) {
            return;
        }
        const { highlighted } = event.detail;
        getFocusedTabInfo().then((tabInfo) => {
            const { tabId } = tabInfo;
            this.currentTabId = tabId;
            setTabHighlighted(tabId, highlighted, {
                pulse: true,
                state: 'success',
            });
        });
    }

    openModal() {
        this.isModalOpen = true;
    }

    uploadfalse(){
          // Dispatch the custom event to the parent
        this.showUpload = false;
        console.log('this.showUpload',this.showUpload);
        this.dispatchEvent(
            new CustomEvent('showupload', {
                detail: this.showUpload,
                bubbles: false,
                composed: false
            })
        );
    }

    closeModal() {
        this.isModalOpen = false;
        //this.closeCurrentTab();
       // this.handleListViewNavigation();
       
        this.uploadfalse();

    }

    

    submitDetails() {
        // You can do your logic here before closing
        this.isModalOpen = false;
        this.uploadfalse();
       // this.closeCurrentTab();
       // handleListViewNavigation()
    }

    handleListViewNavigation() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Case',
                actionName: 'list'
            },
            state: {
                filterName: 'Recent' 
            }
        });
    }

    @api
    myRecordId;

    get acceptedFormats() {
        return ['.csv'];
    }

    // handleUploadFinished(event) {
    //     // Get the list of uploaded files
    //     const uploadedFile = event.detail.files;
    //     console.log('FILE DATA',uploadedFile);

    //     csvFileData({ contentDocumentId: uploadedFile[0].documentId })
    //         .then(result => {
    //             console.log('file uploaded successfully=>' + JSON.stringify(result));
    //             this.showToast('Success', 'File uploaded successfully', 'success');
    //             this.handleListViewNavigation();

    //         }).catch(error => {
    //             console.log('error in upload file=>' + JSON.stringify(error));
    //             this.showToast('Error', 'Error in uploading file', 'error');
    //         });
    // }

    handleUploadFinished(event) {
    // Get the list of uploaded files
    const uploadedFile = event.detail.files;
    console.log('FILE DATA',uploadedFile);

    csvFileData({ contentDocumentId: uploadedFile[0].documentId })
        .then(result => {
            console.log('file uploaded successfully=>' + JSON.stringify(result));
            this.showToast('Success', 'File uploaded successfully', 'success');
            this.closeModal();
            this.handleListViewNavigation();
        }).catch(error => {
            console.log('error in upload file=>', error);
            // Extract the actual error message from the response
            const errorMsg = error.body?.message || error.message || 'Error in uploading file';
            this.showToast('Error', errorMsg, 'error');
        });
}
}